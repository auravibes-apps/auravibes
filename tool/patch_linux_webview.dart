import 'dart:io';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart patch_linux_webview.dart <CMakeLists.txt>');
    exitCode = 1;
    return;
  }
  try {
    patchLinuxWebview(File(args.single));
  } on Object catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}

void patchLinuxWebview(File cmakeFile) {
  var source = cmakeFile.readAsStringSync();
  const oldTarget = 'set(PLUGIN_NAME "flutter_inappwebview_linux_plugin")';
  const newTarget = 'set(PLUGIN_NAME "flutter_inappwebview_linux_fx_plugin")';
  if (source.contains(oldTarget)) {
    source = source.replaceFirst(oldTarget, newTarget);
  } else if (!source.contains(newTarget)) {
    throw StateError('Unexpected Linux plugin target in ${cmakeFile.path}');
  }

  const oldFlag =
      r'set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} '
      '-Wno-deprecated-literal-operator")';
  const guardedFlag = r'''
set(_restore_required_flags "${CMAKE_REQUIRED_FLAGS}")
set(CMAKE_REQUIRED_FLAGS "${CMAKE_REQUIRED_FLAGS} -Werror")
check_cxx_compiler_flag(
  "-Wno-deprecated-literal-operator"
  HAS_DEPRECATED_LITERAL_OPERATOR_FLAG
)
set(CMAKE_REQUIRED_FLAGS "${_restore_required_flags}")
unset(_restore_required_flags)
if(HAS_DEPRECATED_LITERAL_OPERATOR_FLAG)
  set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wno-deprecated-literal-operator")
endif()''';
  if (source.contains(oldFlag) &&
      !source.contains('HAS_DEPRECATED_LITERAL_OPERATOR_FLAG')) {
    source = source.replaceFirst(oldFlag, guardedFlag);
  } else if (source.contains('-Wno-deprecated-literal-operator') &&
      !source.contains('HAS_DEPRECATED_LITERAL_OPERATOR_FLAG')) {
    throw StateError('Unexpected Linux compiler flag in ${cmakeFile.path}');
  }
  cmakeFile.writeAsStringSync(source);

  final sourceFile = File(
    '${cmakeFile.parent.path}/in_app_webview/in_app_webview.cc',
  );
  source = sourceFile.readAsStringSync();
  const marker =
      'std::optional<std::string> InAppWebView::getMetaThemeColor() const {';
  final start = source.indexOf(marker);
  if (start < 0) {
    throw StateError('Theme color method not found in ${sourceFile.path}');
  }
  final end = source.indexOf('\n}\n', start);
  if (end < 0) {
    throw StateError('Theme color method end not found in ${sourceFile.path}');
  }
  var method = source.substring(start, end + 2);
  const guard = '#if WEBKIT_CHECK_VERSION(2, 50, 0)';
  const fallback = '#else\n  return std::nullopt;\n#endif';
  if (!method.contains(guard)) {
    const declaration = '  WebKitColor color;';
    const result = '  return std::string(hexColor);';
    if (!method.contains(declaration) || !method.contains(result)) {
      throw StateError(
        'Unexpected theme color implementation in ${sourceFile.path}',
      );
    }
    method = method.replaceFirst(declaration, '$guard\n$declaration');
    method = method.replaceFirst(result, '$result\n$fallback');
  }
  if (!method.contains(guard) || !method.contains(fallback)) {
    throw StateError(
      'Theme color compatibility guard missing in ${sourceFile.path}',
    );
  }
  sourceFile.writeAsStringSync(source.replaceRange(start, end + 2, method));

  final header = File(
    '${cmakeFile.parent.path}/include/flutter_inappwebview_linux/flutter_inappwebview_linux_plugin.h',
  );
  if (!header.existsSync()) {
    throw StateError('Linux plugin header not found in ${header.parent.path}');
  }
  final compat = File(
    '${cmakeFile.parent.path}/include/flutter_inappwebview_linux_fx/flutter_inappwebview_linux_plugin.h',
  );
  compat.parent.createSync(recursive: true);
  compat.writeAsStringSync(header.readAsStringSync());
}

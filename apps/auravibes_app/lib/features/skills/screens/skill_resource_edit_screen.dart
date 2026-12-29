import 'package:auravibes_app/domain/entities/skill_resource_entity.dart';
import 'package:auravibes_app/features/markdown/markdown_editor_launcher.dart';
import 'package:auravibes_app/features/markdown/widgets/markdown_preview_field.dart';
import 'package:auravibes_app/features/skills/models/skill_detail.dart';
import 'package:auravibes_app/features/skills/providers/skill_detail_provider.dart';
import 'package:auravibes_app/features/skills/providers/skill_resources_provider.dart';
import 'package:auravibes_app/features/skills/usecases/resolved_skill_resource.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/router/draft_exit_guard.dart';
import 'package:auravibes_app/router/workspace_route.dart';
import 'package:auravibes_app/widgets/app_screen.dart';
import 'package:auravibes_app/widgets/aura_app_bar_with_drawer.dart';
import 'package:auravibes_app/widgets/bottom_padding.dart';
import 'package:auravibes_app/widgets/draft_exit_scope.dart';
import 'package:auravibes_app/widgets/route_recovery_view.dart';
import 'package:auravibes_app/widgets/text_locale.dart';
import 'package:auravibes_engine/auravibes_engine.dart'
    show AppSkillResourceDefinition;
import 'package:auravibes_ui/ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _skillResourceContentMaxCharacters = 50000;

typedef _SkillResourceViewData = ({
  AsyncValue<SkillResourceEntity?>? resourceAsync,
  SkillResourceEntity? resource,
  AppSkillResourceDefinition? staticResource,
});
typedef _SkillResourceRenderData = ({
  _SkillResourceViewData viewData,
  AsyncValue<SkillDetail?> detailAsync,
  String titleKey,
  String? parentTitle,
});

class const SkillResourceEditScreen({
  required final String workspaceId,
  required final String skillId,
  final String? resourceId,
  super.key,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<SkillResourceEditScreen> createState() =>
      _SkillResourceEditScreenState();
}

class _SkillResourceEditScreenState
    extends ConsumerState<SkillResourceEditScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contentController = TextEditingController();
  bool _initialized = false;
  final _exitGuard = DraftExitGuard();
  bool _isSaving = false;
  bool _isReadOnly = false;
  ({String title, String description, String content}) _savedSnapshot = (
    title: '',
    description: '',
    content: '',
  );
  ({String title, String description, String content}) get _snapshot => (
    title: _titleController.text,
    description: _descriptionController.text,
    content: _contentController.text,
  );
  bool get _isDirty =>
      _initialized && !_isReadOnly && _snapshot != _savedSnapshot;

  bool get _isCreate => widget.resourceId == null;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      skillDetailProvider(widget.workspaceId, widget.skillId),
    );
    final renderData = _resourceScreenData(this, detailAsync);

    return DraftExitScope(
      guard: _exitGuard,
      child: _SkillResourceScreenView(state: this, renderData: renderData),
    );
  }

  void _initialize(
    SkillResourceEntity? resource,
    AppSkillResourceDefinition? staticResource,
  ) {
    if (_initialized || !_hasInitialResource(resource, staticResource)) return;

    _initializeFieldValues(resource, staticResource);
    _isReadOnly = staticResource != null;
    _savedSnapshot = _snapshot;
    _initialized = true;
  }

  void _setFieldValues(String title, String description, String content) {
    _titleController.text = title;
    _descriptionController.text = description;
    _contentController.text = content;
  }

  void _updateState(VoidCallback callback) => setState(callback);

  void _retrySkill() =>
      ref.invalidate(skillDetailProvider(widget.workspaceId, widget.skillId));

  void _retryResource() {
    final resourceId = widget.resourceId;
    if (resourceId == null) return;
    ref.invalidate(skillResourceProvider(widget.workspaceId, resourceId));
  }
}

extension on _SkillResourceEditScreenState {
  _SkillResourceViewData _viewData(SkillDetail? detail) {
    final resourceId = widget.resourceId;
    final resourceAsync = resourceId == null
        ? null
        : ref.watch(skillResourceProvider(widget.workspaceId, resourceId));

    return (
      resourceAsync: resourceAsync,
      resource: resourceAsync?.value,
      staticResource: _staticResource(detail),
    );
  }

  String _titleKey(AppSkillResourceDefinition? staticResource) {
    if (_isCreate) return LocaleKeys.skills_resource_create_title;
    if (staticResource != null) return LocaleKeys.skills_resource_view_title;

    return LocaleKeys.skills_resource_edit_title;
  }

  AppSkillResourceDefinition? _staticResource(SkillDetail? detail) {
    final resourceId = widget.resourceId;
    if (resourceId == null || detail == null || detail.isUserSkill) return null;

    return detail.appResources
        .where((resource) => resource.slug == resourceId)
        .firstOrNull;
  }

  bool _hasInitialResource(
    SkillResourceEntity? resource,
    AppSkillResourceDefinition? staticResource,
  ) => _isCreate || resource != null || staticResource != null;

  void _initializeFieldValues(
    SkillResourceEntity? resource,
    AppSkillResourceDefinition? staticResource,
  ) {
    if (resource case final value?) {
      _setFieldValues(value.title, value.description, value.content);
    } else if (staticResource case final value?) {
      _setFieldValues(value.title, value.description, value.content);
    }
  }

  void _bindExitGuard() => _exitGuard.bind(
    readers: (isDirty: () => _isDirty, isSaving: () => _isSaving),
    callbacks: .new(
      onReturn: (context) => SkillDetailRoute(
        workspaceId: widget.workspaceId,
        skillId: widget.skillId,
      ).go(context),
    ),
  );
}

_SkillResourceRenderData _resourceScreenData(
  _SkillResourceEditScreenState state,
  AsyncValue<SkillDetail?> detailAsync,
) {
  final detail = detailAsync.value;
  final viewData = state._viewData(detail);
  state
    .._initialize(viewData.resource, viewData.staticResource)
    .._bindExitGuard();

  return (
    viewData: viewData,
    detailAsync: detailAsync,
    titleKey: state._titleKey(viewData.staticResource),
    parentTitle: detail?.title,
  );
}

class const _SkillResourceScreenView({
  required final _SkillResourceEditScreenState state,
  required final _SkillResourceRenderData renderData,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppScreen(
    child: _SkillResourceScreenContent(
      state: state,
      viewData: renderData.viewData,
      detailAsync: renderData.detailAsync,
      parentTitle: renderData.parentTitle,
    ),
    appBar: _SkillResourceAppBar(state: state, titleKey: renderData.titleKey),
  );
}

class const _SkillResourceScreenContent({
  required final _SkillResourceEditScreenState state,
  required final _SkillResourceViewData viewData,
  required final AsyncValue<SkillDetail?> detailAsync,
  required final String? parentTitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      if (parentTitle case final title?)
        _SkillResourceParentTitle(title: title),
      if (viewData.staticResource != null)
        const _SkillResourceReadOnlyMessage(),
      Expanded(
        child: _SkillResourceParentGate(
          state: state,
          detailAsync: detailAsync,
          viewData: viewData,
        ),
      ),
    ],
  );
}

class const _SkillResourceParentTitle({required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(
      LocaleKeys.skills_resource_parent.tr(args: [title], context: context),
    ),
  );
}

class const _SkillResourceReadOnlyMessage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(12),
    child: TextLocale(LocaleKeys.skills_screen_app_read_only),
  );
}

class const _SkillResourceAppBar({
  required final _SkillResourceEditScreenState state,
  required final String titleKey,
}) extends StatelessWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AuraAppBarWithDrawer(
    title: TextLocale(titleKey),
    leading: AuraIconButton(
      icon: Icons.arrow_back,
      onPressed: () => state._exitGuard.pop(context),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    ),
  );
}

extension on _SkillResourceEditScreenState {
  Future<void> _editDescription(BuildContext context) async {
    final result = await MarkdownEditorLauncher.show(
      context,
      options: (
        initialMarkdown: _descriptionController.text,
        maxCharacters: 240,
        titleKey: LocaleKeys.markdown_editor_resource_description,
        draftHintKey: LocaleKeys.markdown_editor_resource_hint,
      ),
    );
    if (result == null || !mounted) return;

    _updateState(() => _descriptionController.text = result);
  }

  Future<void> _editContent(BuildContext context) async {
    final result = await MarkdownEditorLauncher.show(
      context,
      options: (
        initialMarkdown: _contentController.text,
        maxCharacters: _skillResourceContentMaxCharacters,
        titleKey: LocaleKeys.markdown_editor_resource_content,
        draftHintKey: LocaleKeys.markdown_editor_resource_hint,
      ),
    );
    if (result == null || !mounted) return;

    _updateState(() => _contentController.text = result);
  }

  Future<void> _save(BuildContext context) async {
    if (_isSaving) return;
    _updateState(() => _isSaving = true);
    try {
      await _saveResource();
      _completeMutation();
      if (context.mounted) await _exitGuard.pop(context, true);
    } on Object {
      if (context.mounted) _showSaveError(context);
    } finally {
      if (mounted) _updateState(() => _isSaving = false);
    }
  }

  Future<void> _saveResource() async {
    if (_isCreate) {
      final _ = await ref.read(
        createSkillResourceUsecaseProvider(widget.workspaceId),
      )(widget.skillId, _createSkillResource(this));

      return;
    }
    final resourceId = widget.resourceId;
    if (resourceId == null) return;
    final _ = await ref.read(
      updateSkillResourceUsecaseProvider(widget.workspaceId),
    )(resourceId, _updateSkillResource(this));
  }

  Future<void> _delete(BuildContext context) async {
    final resourceId = widget.resourceId;
    if (resourceId == null) return;
    if (!await _confirmDelete(context) || !context.mounted) return;

    _updateState(() => _isSaving = true);
    await _performDelete(context, resourceId);
  }

  Future<void> _performDelete(BuildContext context, String resourceId) async {
    try {
      final _ = await ref.read(deleteSkillResourceProvider(widget.workspaceId))(
        resourceId,
      );
      _completeMutation();
      if (context.mounted) await _exitGuard.pop(context, true);
    } on Object {
      if (context.mounted) _showSaveError(context);
    } finally {
      if (mounted) _updateState(() => _isSaving = false);
    }
  }

  void _completeMutation() {
    ref.invalidate(skillResourcesProvider(widget.workspaceId, widget.skillId));
    _savedSnapshot = _snapshot;
    _isSaving = false;
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const _SkillResourceDeleteDialog(),
    );

    return result == true;
  }

  void _showSaveError(BuildContext context) {
    final _ = AuraSnackBars.show(
      context: context,
      content: Text(LocaleKeys.skills_resource_save_error.tr(context: context)),
      variant: .error,
    );
  }
}

class const _SkillResourceParentGate({
  required final _SkillResourceEditScreenState state,
  required final AsyncValue<SkillDetail?> detailAsync,
  required final _SkillResourceViewData viewData,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (detailAsync case AsyncError()) {
      return RouteRecoveryView(
        messageKey: LocaleKeys.skills_screen_detail_load_error,
        onRetry: state._retrySkill,
        embedded: true,
      );
    }
    if (detailAsync is AsyncLoading && !detailAsync.hasValue) {
      return const Center(child: AuraSpinner());
    }

    return _SkillResourceBody(
      state: state,
      resourceAsync: viewData.resourceAsync,
      resource: viewData.resource,
      staticResource: viewData.staticResource,
    );
  }
}

class const _SkillResourceBody({
  required final _SkillResourceEditScreenState state,
  required final AsyncValue<SkillResourceEntity?>? resourceAsync,
  required final SkillResourceEntity? resource,
  required final AppSkillResourceDefinition? staticResource,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (resourceAsync case AsyncError()) {
      return RouteRecoveryView(
        messageKey: LocaleKeys.skills_resource_load_error,
        onRetry: state._retryResource,
        embedded: true,
      );
    }
    if (state.widget.resourceId != null &&
        resource == null &&
        staticResource == null) {
      return _SkillResourceNotFound(resourceAsync: resourceAsync);
    }

    return _SkillResourceForm(
      state: state,
      resource: resource,
      staticResource: staticResource,
    );
  }
}

class const _SkillResourceNotFound({
  required final AsyncValue<SkillResourceEntity?>? resourceAsync,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (resourceAsync == null || resourceAsync is AsyncLoading) {
      return const Center(child: AuraSpinner());
    }

    return const Center(
      child: AuraText(child: TextLocale(LocaleKeys.skills_resource_not_found)),
    );
  }
}

class const _SkillResourceForm({
  required final _SkillResourceEditScreenState state,
  required final SkillResourceEntity? resource,
  required final AppSkillResourceDefinition? staticResource,
}) extends StatelessWidget {
  static const _contentPadding = 12.0;

  @override
  Widget build(BuildContext context) {
    final isReadOnly = staticResource != null;
    final slug = resource?.slug ?? staticResource?.slug;

    return ListView(
      padding: _paddingFor(context),
      children: [
        _SkillResourceFormCard(
          state: state,
          isReadOnly: isReadOnly,
          slug: slug,
        ),
      ],
      keyboardDismissBehavior: .onDrag,
    );
  }

  EdgeInsets _paddingFor(BuildContext context) => const EdgeInsets.all(
    _contentPadding,
  ).copyWith(bottom: BottomPadding.of(context, minimum: _contentPadding));
}

class const _SkillResourceFormCard({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
  required final String? slug,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraCard(
    child: AuraColumn(
      children: [
        _SkillResourceIdentityFields(
          state: state,
          isReadOnly: isReadOnly,
          slug: slug,
        ),
        _SkillResourceContentFields(state: state, isReadOnly: isReadOnly),
        if (!isReadOnly) _SkillResourceFormActions(state: state),
      ],
      spacing: .md,
      crossAxisAlignment: .start,
    ),
  );
}

class const _SkillResourceIdentityFields({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
  required final String? slug,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      if (slug case final slug?) _SkillResourceSlugField(slug: slug),
      _SkillResourceTitleInput(state: state, isReadOnly: isReadOnly),
    ],
    spacing: .md,
    crossAxisAlignment: .start,
  );
}

class const _SkillResourceTitleInput({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraInput(
    controller: state._titleController,
    label: Text(LocaleKeys.skills_resource_title_label.tr(context: context)),
    textInputAction: isReadOnly ? null : .done,
    enabled: !isReadOnly,
    onSubmitted: !isReadOnly && !state._isSaving
        ? (_) => state._save(context)
        : null,
  );
}

class const _SkillResourceContentFields({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      _SkillResourceDescriptionField(state: state, isReadOnly: isReadOnly),
      _SkillResourceContentField(state: state, isReadOnly: isReadOnly),
    ],
    spacing: .md,
    crossAxisAlignment: .start,
  );
}

class const _SkillResourceDescriptionField({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MarkdownPreviewField(
    controller: state._descriptionController,
    titleKey: LocaleKeys.skills_resource_description_label,
    editKey: LocaleKeys.skills_resource_edit_description,
    emptyKey: LocaleKeys.skills_resource_description_empty,
    onEdit: () => state._editDescription(context),
    isReadOnly: isReadOnly,
  );
}

class const _SkillResourceContentField({
  required final _SkillResourceEditScreenState state,
  required final bool isReadOnly,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MarkdownPreviewField(
    controller: state._contentController,
    titleKey: LocaleKeys.skills_resource_content_label,
    editKey: LocaleKeys.skills_resource_edit_content,
    emptyKey: LocaleKeys.skills_resource_content_empty,
    onEdit: () => state._editContent(context),
    isReadOnly: isReadOnly,
  );
}

class const _SkillResourceSlugField({required final String slug})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraColumn(
    children: [
      const AuraText(child: TextLocale(LocaleKeys.skills_resource_slug_label)),
      AuraSelectableText(slug),
    ],
    spacing: .xs,
    crossAxisAlignment: .start,
  );
}

class const _SkillResourceActions({
  required final _SkillResourceEditScreenState state,
  required final VoidCallback? onDelete,
  required final VoidCallback onSave,
}) extends StatelessWidget {
  MainAxisAlignment get _alignment => onDelete == null ? .end : .spaceBetween;

  @override
  Widget build(BuildContext context) {
    return OverflowBar(
      alignment: _alignment,
      overflowSpacing: context.auraTheme.spacing.sm,
      overflowAlignment: .end,
      children: [
        if (onDelete case final delete?)
          _SkillResourceDeleteButton(onPressed: delete),
        AuraButton(
          onPressed: onSave,
          child: Text(LocaleKeys.skills_resource_save.tr(context: context)),
          disabled: state._isSaving,
        ),
      ],
    );
  }
}

class const _SkillResourceFormActions({
  required final _SkillResourceEditScreenState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _SkillResourceActions(
    state: state,
    onDelete: state._isCreate ? null : () => state._delete(context),
    onSave: () => state._save(context),
  );
}

class const _SkillResourceDeleteButton({required final VoidCallback onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraButton(
    onPressed: onPressed,
    child: Text(LocaleKeys.skills_resource_delete_title.tr(context: context)),
    variant: .outlined,
  );
}

class const _SkillResourceDeleteDialog() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AuraConfirmDialog(
    title: const TextLocale(LocaleKeys.skills_resource_delete_title),
    message: const TextLocale(LocaleKeys.skills_resource_delete_confirm),
    confirmLabel: Text(LocaleKeys.common_delete.tr(context: context)),
    cancelLabel: Text(LocaleKeys.common_cancel.tr(context: context)),
    isDestructive: true,
  );
}

SkillResourceToCreate _createSkillResource(
  _SkillResourceEditScreenState state,
) => SkillResourceToCreate(
  title: state._titleController.text,
  description: state._descriptionController.text,
  content: state._contentController.text,
);

SkillResourceToUpdate _updateSkillResource(
  _SkillResourceEditScreenState state,
) => SkillResourceToUpdate(
  title: state._titleController.text,
  description: state._descriptionController.text,
  content: state._contentController.text,
);

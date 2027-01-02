/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:auravibes_server/src/generated/features/conversations/models/background_work_view.dart'
    as _idn3a4nr;
import 'package:auravibes_server/src/generated/features/conversations/models/conversation_label_summary.dart'
    as _il2ljt3z;
import 'package:auravibes_server/src/generated/features/conversations/models/conversation_message_search_result.dart'
    as _inj3grkb;
import 'package:auravibes_server/src/generated/features/conversations/models/conversation_message_view.dart'
    as _icvgm34f;
import 'package:auravibes_server/src/generated/features/conversations/models/conversation_summary.dart'
    as _itibmfuz;
import 'package:auravibes_server/src/generated/features/conversations/models/message_bookmark_view.dart'
    as _iiqbx0k7;
import 'package:auravibes_server/src/generated/features/mcp_catalog/models/mcp_catalog_listing.dart'
    as _ii9o7wlj;
import 'package:auravibes_server/src/generated/features/model_connections/models/api_model.dart'
    as _il9jpql1;
import 'package:auravibes_server/src/generated/features/model_connections/models/api_model_provider.dart'
    as _ifmbbpx3;
import 'package:auravibes_server/src/generated/features/model_connections/models/model_connection_view.dart'
    as _imf0a6vt;
import 'package:auravibes_server/src/generated/features/model_connections/models/workspace_model_selection_view.dart'
    as _ipmnqqs6;
import 'package:auravibes_server/src/generated/features/skills/models/skill_resource_view.dart'
    as _i8gs5y5r;
import 'package:auravibes_server/src/generated/features/workspace_state/models/workspace_resource.dart'
    as _ixyz6pla;
import 'package:auravibes_server/src/generated/features/workspace_views/models/workspace_view.dart'
    as _i7rt6swg;
import 'package:auravibes_server/src/generated/features/workspaces/models/cloud_workspace_erasure_status.dart'
    as _ii5ucqby;
import 'package:auravibes_server/src/generated/features/workspaces/models/cloud_workspace_invite_summary.dart'
    as _i78h3alq;
import 'package:auravibes_server/src/generated/features/workspaces/models/cloud_workspace_member_summary.dart'
    as _i7tlx5z8;
import 'package:auravibes_server/src/generated/features/workspaces/models/cloud_workspace_summary.dart'
    as _iyxk4tde;
import 'package:auravibes_server/src/generated/features/workspaces/models/pending_workspace_invite_summary.dart'
    as _i0azczsv;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;

import 'features/accounts/models/account_summary.dart' as _i0kh9vnq;
import 'features/agents/models/agent_catalog_item.dart' as _iczr9u8f;
import 'features/agents/models/agent_catalog_page.dart' as _ib4whsrz;
import 'features/agents/models/agent_catalog_status.dart' as _i0h0m7az;
import 'features/agents/models/agent_catalog_type.dart' as _icsw3jh1;
import 'features/agents/models/agent_catalog_visibility.dart' as _izubbx9m;
import 'features/agents/models/get_agent_resources_request.dart' as _i84solqu;
import 'features/agents/models/list_agents_request.dart' as _ilueer9m;
import 'features/conversations/models/background_work_record.dart' as _i76zqh14;
import 'features/conversations/models/background_work_view.dart' as _ikckz8j1;
import 'features/conversations/models/bookmark_message_request.dart'
    as _ihrj16d1;
import 'features/conversations/models/cancel_turn_request.dart' as _iarqshx6;
import 'features/conversations/models/cloud_provider_consent_state.dart'
    as _ico4fmpw;
import 'features/conversations/models/cloud_provider_disclosure.dart'
    as _icatmm0a;
import 'features/conversations/models/cloud_provider_grant.dart' as _iusxzhw9;
import 'features/conversations/models/compact_conversation_request.dart'
    as _isyd7s84;
import 'features/conversations/models/connector_write.dart' as _ik5xiz1a;
import 'features/conversations/models/continue_conversation_request.dart'
    as _ialxa16r;
import 'features/conversations/models/continue_turn_request.dart' as _iwrs6sde;
import 'features/conversations/models/conversation.dart' as _iivijtsr;
import 'features/conversations/models/conversation_error_code.dart'
    as _iz6esn7o;
import 'features/conversations/models/conversation_event.dart' as _i77s958n;
import 'features/conversations/models/conversation_event_type.dart'
    as _i5gn99j4;
import 'features/conversations/models/conversation_exception.dart' as _i4box1gt;
import 'features/conversations/models/conversation_execution.dart' as _iznwbo5b;
import 'features/conversations/models/conversation_execution_view.dart'
    as _ij9w9f8d;
import 'features/conversations/models/conversation_job.dart' as _iq1eovrr;
import 'features/conversations/models/conversation_label.dart' as _ifp5ysfq;
import 'features/conversations/models/conversation_label_assignment.dart'
    as _ixuinp9e;
import 'features/conversations/models/conversation_label_summary.dart'
    as _ibysc3rh;
import 'features/conversations/models/conversation_message.dart' as _ibea51bx;
import 'features/conversations/models/conversation_message_search_result.dart'
    as _iz9vdf0f;
import 'features/conversations/models/conversation_message_view.dart'
    as _iutotoh6;
import 'features/conversations/models/conversation_mutation_result.dart'
    as _iz02ruas;
import 'features/conversations/models/conversation_page.dart' as _icl1rfiv;
import 'features/conversations/models/conversation_projection_view.dart'
    as _icx9bns3;
import 'features/conversations/models/conversation_snapshot.dart' as _i4omaws8;
import 'features/conversations/models/conversation_stream_event.dart'
    as _irrmkjcu;
import 'features/conversations/models/conversation_subscribe_request.dart'
    as _i6hxcode;
import 'features/conversations/models/conversation_summary.dart' as _i7a0mfc5;
import 'features/conversations/models/conversation_tool_call.dart' as _iflac717;
import 'features/conversations/models/conversation_tool_call_view.dart'
    as _ic5ojtne;
import 'features/conversations/models/conversation_turn.dart' as _i7mmki1w;
import 'features/conversations/models/conversation_turn_view.dart' as _ir5w321b;
import 'features/conversations/models/conversation_usage.dart' as _iii6xlqw;
import 'features/conversations/models/create_conversation_label_request.dart'
    as _ib1rcjiw;
import 'features/conversations/models/create_conversation_request.dart'
    as _i4shnjby;
import 'features/conversations/models/delete_conversation_label_request.dart'
    as _i71gm7a6;
import 'features/conversations/models/delete_conversation_request.dart'
    as _iqsppx3t;
import 'features/conversations/models/detach_tool_call_request.dart'
    as _iibrmzly;
import 'features/conversations/models/edit_pending_conversation_message_request.dart'
    as _iybdpw96;
import 'features/conversations/models/fork_conversation_request.dart'
    as _i4amghcc;
import 'features/conversations/models/get_conversation_request.dart'
    as _ixb0z1tn;
import 'features/conversations/models/get_turn_request.dart' as _ilyvwvdb;
import 'features/conversations/models/list_background_works_request.dart'
    as _i8d22946;
import 'features/conversations/models/list_conversation_labels_request.dart'
    as _i7gf0at6;
import 'features/conversations/models/list_conversation_messages_request.dart'
    as _it91nt4l;
import 'features/conversations/models/list_conversations_request.dart'
    as _itcpel99;
import 'features/conversations/models/list_message_bookmarks_request.dart'
    as _ii5kz2rj;
import 'features/conversations/models/message_bookmark.dart' as _i7h0nodu;
import 'features/conversations/models/message_bookmark_view.dart' as _i3vkah52;
import 'features/conversations/models/provider_admission.dart' as _i32k4voa;
import 'features/conversations/models/provider_admission_lock.dart'
    as _ih2np1vh;
import 'features/conversations/models/provider_admission_reservation.dart'
    as _i7moywui;
import 'features/conversations/models/queue_conversation_message_request.dart'
    as _ido51m94;
import 'features/conversations/models/remove_pending_conversation_message_request.dart'
    as _iy526sio;
import 'features/conversations/models/rename_conversation_label_request.dart'
    as _iyxy6qz5;
import 'features/conversations/models/reorder_pending_conversation_message_request.dart'
    as _infbxzxr;
import 'features/conversations/models/restore_conversation_checkpoint_request.dart'
    as _ia1pnkb0;
import 'features/conversations/models/search_conversation_messages_request.dart'
    as _iajm9iqs;
import 'features/conversations/models/set_conversation_labels_request.dart'
    as _ibcr547f;
import 'features/conversations/models/start_turn_request.dart' as _iocu6u94;
import 'features/conversations/models/start_turn_result.dart' as _iw8le0j7;
import 'features/conversations/models/stop_background_work_request.dart'
    as _i4yes7gs;
import 'features/conversations/models/stop_conversation_request.dart'
    as _i4cgq7zt;
import 'features/conversations/models/submit_tool_decision_batch_call.dart'
    as _ir42bm8f;
import 'features/conversations/models/submit_tool_decision_batch_request.dart'
    as _itvwh93k;
import 'features/conversations/models/submit_tool_decision_batch_result.dart'
    as _iab6jpet;
import 'features/conversations/models/submit_tool_decision_request.dart'
    as _inla43mu;
import 'features/conversations/models/turn_snapshot.dart' as _ih4jnnah;
import 'features/conversations/models/unbookmark_message_request.dart'
    as _ity1hrw2;
import 'features/conversations/models/update_conversation_request.dart'
    as _ihs4d7mz;
import 'features/conversations/models/update_conversation_settings_request.dart'
    as _i8unm495;
import 'features/mcp_catalog/models/mcp_catalog_connection_option.dart'
    as _ifinrrle;
import 'features/mcp_catalog/models/mcp_catalog_credential_field.dart'
    as _ih7e7tg6;
import 'features/mcp_catalog/models/mcp_catalog_entry.dart' as _iuef8xcy;
import 'features/mcp_catalog/models/mcp_catalog_listing.dart' as _i1plf9k0;
import 'features/mcp_servers/models/create_mcp_server_request.dart'
    as _i6hg2xtf;
import 'features/mcp_servers/models/create_mcp_server_result.dart' as _ihyupc89;
import 'features/mcp_servers/models/delete_mcp_server_request.dart'
    as _iabui7vl;
import 'features/mcp_servers/models/discover_mcp_server_request.dart'
    as _ilmfigs5;
import 'features/mcp_servers/models/discover_mcp_server_result.dart'
    as _i5i328k3;
import 'features/mcp_servers/models/discovered_mcp_tool.dart' as _igzjg3pi;
import 'features/mcp_servers/models/mcp_server_health.dart' as _iw1ftww6;
import 'features/mcp_servers/models/verify_mcp_server_request.dart'
    as _ic37m0ag;
import 'features/mcp_servers/models/verify_mcp_server_result.dart' as _ig6h5o5u;
import 'features/model_connections/models/api_model.dart' as _i8ct1fsr;
import 'features/model_connections/models/api_model_provider.dart' as _ioo5yu9z;
import 'features/model_connections/models/create_model_connection_request.dart'
    as _i4akrsd1;
import 'features/model_connections/models/delete_model_connection_request.dart'
    as _im8o8464;
import 'features/model_connections/models/list_model_connections_request.dart'
    as _iuwdkoab;
import 'features/model_connections/models/list_recent_model_selections_request.dart'
    as _i1bpxcgb;
import 'features/model_connections/models/list_workspace_model_selections_request.dart'
    as _i926jgxf;
import 'features/model_connections/models/model_connection_view.dart'
    as _ikk9qcnz;
import 'features/model_connections/models/model_sync_result.dart' as _il1l34li;
import 'features/model_connections/models/recent_model_selection.dart'
    as _idnhust5;
import 'features/model_connections/models/record_recent_model_selection_request.dart'
    as _igm745lu;
import 'features/model_connections/models/test_and_sync_model_connection_request.dart'
    as _ixyi2mo6;
import 'features/model_connections/models/update_model_connection_request.dart'
    as _iw5yf4pd;
import 'features/model_connections/models/update_workspace_model_selection_policy_request.dart'
    as _izwfsoeu;
import 'features/model_connections/models/verify_model_connection_request.dart'
    as _ic2lxbsg;
import 'features/model_connections/models/verify_model_connection_result.dart'
    as _ibj3h7po;
import 'features/model_connections/models/workspace_model_connection.dart'
    as _ihf3aqrg;
import 'features/model_connections/models/workspace_model_selection_tool_sampling_policy.dart'
    as _i8rogqzm;
import 'features/model_connections/models/workspace_model_selection_view.dart'
    as _i2zocl9o;
import 'features/objects/models/begin_upload_request.dart' as _ii7xucwd;
import 'features/objects/models/begin_upload_result.dart' as _iy4az4cb;
import 'features/objects/models/complete_upload_request.dart' as _ip871ox8;
import 'features/objects/models/delete_object_request.dart' as _iae520xs;
import 'features/objects/models/get_download_request.dart' as _i99cztt4;
import 'features/objects/models/get_download_result.dart' as _ip02joz1;
import 'features/objects/models/object_deletion.dart' as _ii2nljpm;
import 'features/objects/models/object_error_code.dart' as _ivy9wxc7;
import 'features/objects/models/object_exception.dart' as _i4o8es85;
import 'features/objects/models/object_reference.dart' as _ino5s3hv;
import 'features/objects/models/object_result.dart' as _is4lmm7s;
import 'features/objects/models/object_upload.dart' as _i6zmsyes;
import 'features/objects/models/workspace_object.dart' as _i52p5grh;
import 'features/skills/models/create_skill_resource_request.dart' as _izb0w3ju;
import 'features/skills/models/delete_skill_resource_request.dart' as _if1jjut9;
import 'features/skills/models/get_skill_resource_request.dart' as _io015z1p;
import 'features/skills/models/list_skill_resources_request.dart' as _iur8dzti;
import 'features/skills/models/skill_resource.dart' as _injkqvvw;
import 'features/skills/models/skill_resource_view.dart' as _ijpixh1a;
import 'features/skills/models/update_skill_resource_request.dart' as _i7qp26ki;
import 'features/sync/stream/models/workspace_stream_envelope.dart'
    as _i0ekjn7l;
import 'features/sync/stream/models/workspace_stream_envelope_kind.dart'
    as _i4zgsr0a;
import 'features/sync/stream/models/workspace_subscribe_request.dart'
    as _ig40wm3p;
import 'features/workers/models/recurring_worker_schedule.dart' as _ivj0myfi;
import 'features/workers/models/worker_coordinator_lease.dart' as _ifhsy8zv;
import 'features/workspace_context/models/workspace_conversation_context.dart'
    as _ic7cyfzr;
import 'features/workspace_state/models/duplicate_workspace_agent_request.dart'
    as _i887etaa;
import 'features/workspace_state/models/duplicate_workspace_item_request.dart'
    as _i1oaqjf3;
import 'features/workspace_state/models/mutate_workspace_credential_request.dart'
    as _io0q4g8e;
import 'features/workspace_state/models/mutate_workspace_credential_response.dart'
    as _ipy8xct6;
import 'features/workspace_state/models/patch_workspace_state_request.dart'
    as _ipvegfbn;
import 'features/workspace_state/models/patch_workspace_state_response.dart'
    as _ig93yftz;
import 'features/workspace_state/models/put_workspace_secret_request.dart'
    as _ipxnqptw;
import 'features/workspace_state/models/put_workspace_secret_response.dart'
    as _iavc361v;
import 'features/workspace_state/models/read_workspace_state_request.dart'
    as _iz7boq8w;
import 'features/workspace_state/models/read_workspace_state_response.dart'
    as _iqk6zto1;
import 'features/workspace_state/models/workspace_content_report.dart'
    as _i0456l9b;
import 'features/workspace_state/models/workspace_history_policy_request.dart'
    as _i6ina439;
import 'features/workspace_state/models/workspace_history_restore_request.dart'
    as _iveci0ok;
import 'features/workspace_state/models/workspace_patch_operation.dart'
    as _iolo6w4a;
import 'features/workspace_state/models/workspace_patch_operation_kind.dart'
    as _ihbarnlu;
import 'features/workspace_state/models/workspace_record_summary_request.dart'
    as _istj5rvl;
import 'features/workspace_state/models/workspace_reference_record_request.dart'
    as _izw41l59;
import 'features/workspace_state/models/workspace_reference_table_request.dart'
    as _i25xbz7v;
import 'features/workspace_state/models/workspace_reference_target_request.dart'
    as _ib7agc3j;
import 'features/workspace_state/models/workspace_resource.dart' as _iqzfyfs9;
import 'features/workspace_state/models/workspace_resource_kind.dart'
    as _i8d1xr9g;
import 'features/workspace_state/models/workspace_resource_page.dart'
    as _iilez6xa;
import 'features/workspace_state/models/workspace_resource_page_request.dart'
    as _i0vhsjed;
import 'features/workspace_state/models/workspace_revision.dart' as _ihvrwgom;
import 'features/workspace_state/models/workspace_secret.dart' as _iyjw9v2c;
import 'features/workspace_state/models/workspace_secret_kind.dart'
    as _iq96p1l9;
import 'features/workspace_state/models/workspace_secret_scope.dart'
    as _ioqbiy3d;
import 'features/workspace_state/models/workspace_trash_batch.dart'
    as _il63fuk7;
import 'features/workspace_state/models/workspace_trash_request.dart'
    as _i49vb0x7;
import 'features/workspace_state/models/workspace_view_move.dart' as _i00jdb9n;
import 'features/workspace_views/models/workspace_connected_read_exception.dart'
    as _i90blryx;
import 'features/workspace_views/models/workspace_view.dart' as _i97j1as2;
import 'features/workspace_views/models/workspace_view_list_request.dart'
    as _ihx1e06e;
import 'features/workspace_views/models/workspace_view_save_request.dart'
    as _io73c0ad;
import 'features/workspaces/models/accept_workspace_invite_request.dart'
    as _ib7b2bmq;
import 'features/workspaces/models/cloud_workspace.dart' as _iyfjt29r;
import 'features/workspaces/models/cloud_workspace_capabilities.dart'
    as _i1uzipdf;
import 'features/workspaces/models/cloud_workspace_detail.dart' as _ixqnubu3;
import 'features/workspaces/models/cloud_workspace_erasure_status.dart'
    as _ivydga9x;
import 'features/workspaces/models/cloud_workspace_error_code.dart'
    as _ikaytupt;
import 'features/workspaces/models/cloud_workspace_exception.dart' as _iq0v59d3;
import 'features/workspaces/models/cloud_workspace_invite_summary.dart'
    as _i4buxtw8;
import 'features/workspaces/models/cloud_workspace_member_summary.dart'
    as _i3c64tpx;
import 'features/workspaces/models/cloud_workspace_summary.dart' as _iqlfhfv2;
import 'features/workspaces/models/create_cloud_workspace_request.dart'
    as _i2wx1hcz;
import 'features/workspaces/models/decline_workspace_invite_request.dart'
    as _izpvgmoh;
import 'features/workspaces/models/delete_cloud_workspace_request.dart'
    as _irqsg6pc;
import 'features/workspaces/models/erase_cloud_workspace_request.dart'
    as _ik86166c;
import 'features/workspaces/models/get_cloud_workspace_detail_request.dart'
    as _i3slgemv;
import 'features/workspaces/models/invite_workspace_member_request.dart'
    as _iojw3n39;
import 'features/workspaces/models/leave_cloud_workspace_request.dart'
    as _i90hckxm;
import 'features/workspaces/models/list_cloud_workspace_invites_request.dart'
    as _ig64imxt;
import 'features/workspaces/models/list_workspace_members_request.dart'
    as _iop4tnuf;
import 'features/workspaces/models/pending_workspace_invite_summary.dart'
    as _imuwa8ax;
import 'features/workspaces/models/remove_workspace_member_request.dart'
    as _ioya5p5j;
import 'features/workspaces/models/rename_cloud_workspace_request.dart'
    as _ifsfc78n;
import 'features/workspaces/models/renew_workspace_invite_request.dart'
    as _ivko4e0f;
import 'features/workspaces/models/retry_cloud_workspace_erasure_request.dart'
    as _iber7w4r;
import 'features/workspaces/models/revoke_workspace_invite_request.dart'
    as _iwlbozzh;
import 'features/workspaces/models/transfer_cloud_workspace_ownership_request.dart'
    as _i7ana9ux;
import 'features/workspaces/models/update_workspace_member_role_request.dart'
    as _i2qmz98c;
import 'features/workspaces/models/workspace_audit_record.dart' as _ifp2sq2r;
import 'features/workspaces/models/workspace_erasure_request.dart' as _iu5zc1k0;
import 'features/workspaces/models/workspace_event.dart' as _ivvnnphu;
import 'features/workspaces/models/workspace_invite.dart' as _ilpykuxc;
import 'features/workspaces/models/workspace_member.dart' as _i56tb1yu;
import 'features/workspaces/models/workspace_mutation_receipt.dart'
    as _ia614g7d;
export 'features/accounts/models/account_summary.dart';
export 'features/agents/models/agent_catalog_item.dart';
export 'features/agents/models/agent_catalog_page.dart';
export 'features/agents/models/agent_catalog_status.dart';
export 'features/agents/models/agent_catalog_type.dart';
export 'features/agents/models/agent_catalog_visibility.dart';
export 'features/agents/models/get_agent_resources_request.dart';
export 'features/agents/models/list_agents_request.dart';
export 'features/conversations/models/background_work_record.dart';
export 'features/conversations/models/background_work_view.dart';
export 'features/conversations/models/bookmark_message_request.dart';
export 'features/conversations/models/cancel_turn_request.dart';
export 'features/conversations/models/cloud_provider_consent_state.dart';
export 'features/conversations/models/cloud_provider_disclosure.dart';
export 'features/conversations/models/cloud_provider_grant.dart';
export 'features/conversations/models/compact_conversation_request.dart';
export 'features/conversations/models/connector_write.dart';
export 'features/conversations/models/continue_conversation_request.dart';
export 'features/conversations/models/continue_turn_request.dart';
export 'features/conversations/models/conversation.dart';
export 'features/conversations/models/conversation_error_code.dart';
export 'features/conversations/models/conversation_event.dart';
export 'features/conversations/models/conversation_event_type.dart';
export 'features/conversations/models/conversation_exception.dart';
export 'features/conversations/models/conversation_execution.dart';
export 'features/conversations/models/conversation_execution_view.dart';
export 'features/conversations/models/conversation_job.dart';
export 'features/conversations/models/conversation_label.dart';
export 'features/conversations/models/conversation_label_assignment.dart';
export 'features/conversations/models/conversation_label_summary.dart';
export 'features/conversations/models/conversation_message.dart';
export 'features/conversations/models/conversation_message_search_result.dart';
export 'features/conversations/models/conversation_message_view.dart';
export 'features/conversations/models/conversation_mutation_result.dart';
export 'features/conversations/models/conversation_page.dart';
export 'features/conversations/models/conversation_projection_view.dart';
export 'features/conversations/models/conversation_snapshot.dart';
export 'features/conversations/models/conversation_stream_event.dart';
export 'features/conversations/models/conversation_subscribe_request.dart';
export 'features/conversations/models/conversation_summary.dart';
export 'features/conversations/models/conversation_tool_call.dart';
export 'features/conversations/models/conversation_tool_call_view.dart';
export 'features/conversations/models/conversation_turn.dart';
export 'features/conversations/models/conversation_turn_view.dart';
export 'features/conversations/models/conversation_usage.dart';
export 'features/conversations/models/create_conversation_label_request.dart';
export 'features/conversations/models/create_conversation_request.dart';
export 'features/conversations/models/delete_conversation_label_request.dart';
export 'features/conversations/models/delete_conversation_request.dart';
export 'features/conversations/models/detach_tool_call_request.dart';
export 'features/conversations/models/edit_pending_conversation_message_request.dart';
export 'features/conversations/models/fork_conversation_request.dart';
export 'features/conversations/models/get_conversation_request.dart';
export 'features/conversations/models/get_turn_request.dart';
export 'features/conversations/models/list_background_works_request.dart';
export 'features/conversations/models/list_conversation_labels_request.dart';
export 'features/conversations/models/list_conversation_messages_request.dart';
export 'features/conversations/models/list_conversations_request.dart';
export 'features/conversations/models/list_message_bookmarks_request.dart';
export 'features/conversations/models/message_bookmark.dart';
export 'features/conversations/models/message_bookmark_view.dart';
export 'features/conversations/models/provider_admission.dart';
export 'features/conversations/models/provider_admission_lock.dart';
export 'features/conversations/models/provider_admission_reservation.dart';
export 'features/conversations/models/queue_conversation_message_request.dart';
export 'features/conversations/models/remove_pending_conversation_message_request.dart';
export 'features/conversations/models/rename_conversation_label_request.dart';
export 'features/conversations/models/reorder_pending_conversation_message_request.dart';
export 'features/conversations/models/restore_conversation_checkpoint_request.dart';
export 'features/conversations/models/search_conversation_messages_request.dart';
export 'features/conversations/models/set_conversation_labels_request.dart';
export 'features/conversations/models/start_turn_request.dart';
export 'features/conversations/models/start_turn_result.dart';
export 'features/conversations/models/stop_background_work_request.dart';
export 'features/conversations/models/stop_conversation_request.dart';
export 'features/conversations/models/submit_tool_decision_batch_call.dart';
export 'features/conversations/models/submit_tool_decision_batch_request.dart';
export 'features/conversations/models/submit_tool_decision_batch_result.dart';
export 'features/conversations/models/submit_tool_decision_request.dart';
export 'features/conversations/models/turn_snapshot.dart';
export 'features/conversations/models/unbookmark_message_request.dart';
export 'features/conversations/models/update_conversation_request.dart';
export 'features/conversations/models/update_conversation_settings_request.dart';
export 'features/mcp_catalog/models/mcp_catalog_connection_option.dart';
export 'features/mcp_catalog/models/mcp_catalog_credential_field.dart';
export 'features/mcp_catalog/models/mcp_catalog_entry.dart';
export 'features/mcp_catalog/models/mcp_catalog_listing.dart';
export 'features/mcp_servers/models/create_mcp_server_request.dart';
export 'features/mcp_servers/models/create_mcp_server_result.dart';
export 'features/mcp_servers/models/delete_mcp_server_request.dart';
export 'features/mcp_servers/models/discover_mcp_server_request.dart';
export 'features/mcp_servers/models/discover_mcp_server_result.dart';
export 'features/mcp_servers/models/discovered_mcp_tool.dart';
export 'features/mcp_servers/models/mcp_server_health.dart';
export 'features/mcp_servers/models/verify_mcp_server_request.dart';
export 'features/mcp_servers/models/verify_mcp_server_result.dart';
export 'features/model_connections/models/api_model.dart';
export 'features/model_connections/models/api_model_provider.dart';
export 'features/model_connections/models/create_model_connection_request.dart';
export 'features/model_connections/models/delete_model_connection_request.dart';
export 'features/model_connections/models/list_model_connections_request.dart';
export 'features/model_connections/models/list_recent_model_selections_request.dart';
export 'features/model_connections/models/list_workspace_model_selections_request.dart';
export 'features/model_connections/models/model_connection_view.dart';
export 'features/model_connections/models/model_sync_result.dart';
export 'features/model_connections/models/recent_model_selection.dart';
export 'features/model_connections/models/record_recent_model_selection_request.dart';
export 'features/model_connections/models/test_and_sync_model_connection_request.dart';
export 'features/model_connections/models/update_model_connection_request.dart';
export 'features/model_connections/models/update_workspace_model_selection_policy_request.dart';
export 'features/model_connections/models/verify_model_connection_request.dart';
export 'features/model_connections/models/verify_model_connection_result.dart';
export 'features/model_connections/models/workspace_model_connection.dart';
export 'features/model_connections/models/workspace_model_selection_tool_sampling_policy.dart';
export 'features/model_connections/models/workspace_model_selection_view.dart';
export 'features/objects/models/begin_upload_request.dart';
export 'features/objects/models/begin_upload_result.dart';
export 'features/objects/models/complete_upload_request.dart';
export 'features/objects/models/delete_object_request.dart';
export 'features/objects/models/get_download_request.dart';
export 'features/objects/models/get_download_result.dart';
export 'features/objects/models/object_deletion.dart';
export 'features/objects/models/object_error_code.dart';
export 'features/objects/models/object_exception.dart';
export 'features/objects/models/object_reference.dart';
export 'features/objects/models/object_result.dart';
export 'features/objects/models/object_upload.dart';
export 'features/objects/models/workspace_object.dart';
export 'features/skills/models/create_skill_resource_request.dart';
export 'features/skills/models/delete_skill_resource_request.dart';
export 'features/skills/models/get_skill_resource_request.dart';
export 'features/skills/models/list_skill_resources_request.dart';
export 'features/skills/models/skill_resource.dart';
export 'features/skills/models/skill_resource_view.dart';
export 'features/skills/models/update_skill_resource_request.dart';
export 'features/sync/stream/models/workspace_stream_envelope.dart';
export 'features/sync/stream/models/workspace_stream_envelope_kind.dart';
export 'features/sync/stream/models/workspace_subscribe_request.dart';
export 'features/workers/models/recurring_worker_schedule.dart';
export 'features/workers/models/worker_coordinator_lease.dart';
export 'features/workspace_context/models/workspace_conversation_context.dart';
export 'features/workspace_state/models/duplicate_workspace_agent_request.dart';
export 'features/workspace_state/models/duplicate_workspace_item_request.dart';
export 'features/workspace_state/models/mutate_workspace_credential_request.dart';
export 'features/workspace_state/models/mutate_workspace_credential_response.dart';
export 'features/workspace_state/models/patch_workspace_state_request.dart';
export 'features/workspace_state/models/patch_workspace_state_response.dart';
export 'features/workspace_state/models/put_workspace_secret_request.dart';
export 'features/workspace_state/models/put_workspace_secret_response.dart';
export 'features/workspace_state/models/read_workspace_state_request.dart';
export 'features/workspace_state/models/read_workspace_state_response.dart';
export 'features/workspace_state/models/workspace_content_report.dart';
export 'features/workspace_state/models/workspace_history_policy_request.dart';
export 'features/workspace_state/models/workspace_history_restore_request.dart';
export 'features/workspace_state/models/workspace_patch_operation.dart';
export 'features/workspace_state/models/workspace_patch_operation_kind.dart';
export 'features/workspace_state/models/workspace_record_summary_request.dart';
export 'features/workspace_state/models/workspace_reference_record_request.dart';
export 'features/workspace_state/models/workspace_reference_table_request.dart';
export 'features/workspace_state/models/workspace_reference_target_request.dart';
export 'features/workspace_state/models/workspace_resource.dart';
export 'features/workspace_state/models/workspace_resource_kind.dart';
export 'features/workspace_state/models/workspace_resource_page.dart';
export 'features/workspace_state/models/workspace_resource_page_request.dart';
export 'features/workspace_state/models/workspace_revision.dart';
export 'features/workspace_state/models/workspace_secret.dart';
export 'features/workspace_state/models/workspace_secret_kind.dart';
export 'features/workspace_state/models/workspace_secret_scope.dart';
export 'features/workspace_state/models/workspace_trash_batch.dart';
export 'features/workspace_state/models/workspace_trash_request.dart';
export 'features/workspace_state/models/workspace_view_move.dart';
export 'features/workspace_views/models/workspace_connected_read_exception.dart';
export 'features/workspace_views/models/workspace_view.dart';
export 'features/workspace_views/models/workspace_view_list_request.dart';
export 'features/workspace_views/models/workspace_view_save_request.dart';
export 'features/workspaces/models/accept_workspace_invite_request.dart';
export 'features/workspaces/models/cloud_workspace.dart';
export 'features/workspaces/models/cloud_workspace_capabilities.dart';
export 'features/workspaces/models/cloud_workspace_detail.dart';
export 'features/workspaces/models/cloud_workspace_erasure_status.dart';
export 'features/workspaces/models/cloud_workspace_error_code.dart';
export 'features/workspaces/models/cloud_workspace_exception.dart';
export 'features/workspaces/models/cloud_workspace_invite_summary.dart';
export 'features/workspaces/models/cloud_workspace_member_summary.dart';
export 'features/workspaces/models/cloud_workspace_summary.dart';
export 'features/workspaces/models/create_cloud_workspace_request.dart';
export 'features/workspaces/models/decline_workspace_invite_request.dart';
export 'features/workspaces/models/delete_cloud_workspace_request.dart';
export 'features/workspaces/models/erase_cloud_workspace_request.dart';
export 'features/workspaces/models/get_cloud_workspace_detail_request.dart';
export 'features/workspaces/models/invite_workspace_member_request.dart';
export 'features/workspaces/models/leave_cloud_workspace_request.dart';
export 'features/workspaces/models/list_cloud_workspace_invites_request.dart';
export 'features/workspaces/models/list_workspace_members_request.dart';
export 'features/workspaces/models/pending_workspace_invite_summary.dart';
export 'features/workspaces/models/remove_workspace_member_request.dart';
export 'features/workspaces/models/rename_cloud_workspace_request.dart';
export 'features/workspaces/models/renew_workspace_invite_request.dart';
export 'features/workspaces/models/retry_cloud_workspace_erasure_request.dart';
export 'features/workspaces/models/revoke_workspace_invite_request.dart';
export 'features/workspaces/models/transfer_cloud_workspace_ownership_request.dart';
export 'features/workspaces/models/update_workspace_member_role_request.dart';
export 'features/workspaces/models/workspace_audit_record.dart';
export 'features/workspaces/models/workspace_erasure_request.dart';
export 'features/workspaces/models/workspace_event.dart';
export 'features/workspaces/models/workspace_invite.dart';
export 'features/workspaces/models/workspace_member.dart';
export 'features/workspaces/models/workspace_mutation_receipt.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_i0kh9vnq.AccountSummary>,
          _is.getType<_iczr9u8f.AgentCatalogItem>,
          _is.getType<_ib4whsrz.AgentCatalogPage>,
          _is.getType<_i0h0m7az.AgentCatalogStatus>,
          _is.getType<_icsw3jh1.AgentCatalogType>,
          _is.getType<_izubbx9m.AgentCatalogVisibility>,
          _is.getType<_i84solqu.GetAgentResourcesRequest>,
          _is.getType<_ilueer9m.ListAgentsRequest>,
          _is.getType<_i76zqh14.BackgroundWorkRecord>,
          _is.getType<_ikckz8j1.BackgroundWorkView>,
          _is.getType<_ihrj16d1.BookmarkMessageRequest>,
          _is.getType<_iarqshx6.CancelTurnRequest>,
          _is.getType<_ico4fmpw.CloudProviderConsentState>,
          _is.getType<_icatmm0a.CloudProviderDisclosure>,
          _is.getType<_iusxzhw9.CloudProviderGrant>,
          _is.getType<_isyd7s84.CompactConversationRequest>,
          _is.getType<_ik5xiz1a.ConnectorWrite>,
          _is.getType<_ialxa16r.ContinueConversationRequest>,
          _is.getType<_iwrs6sde.ContinueTurnRequest>,
          _is.getType<_iivijtsr.Conversation>,
          _is.getType<_iz6esn7o.ConversationErrorCode>,
          _is.getType<_i77s958n.ConversationEvent>,
          _is.getType<_i5gn99j4.ConversationEventType>,
          _is.getType<_i4box1gt.ConversationException>,
          _is.getType<_iznwbo5b.ConversationExecution>,
          _is.getType<_ij9w9f8d.ConversationExecutionView>,
          _is.getType<_iq1eovrr.ConversationJob>,
          _is.getType<_ifp5ysfq.ConversationLabel>,
          _is.getType<_ixuinp9e.ConversationLabelAssignment>,
          _is.getType<_ibysc3rh.ConversationLabelSummary>,
          _is.getType<_ibea51bx.ConversationMessage>,
          _is.getType<_iz9vdf0f.ConversationMessageSearchResult>,
          _is.getType<_iutotoh6.ConversationMessageView>,
          _is.getType<_iz02ruas.ConversationMutationResult>,
          _is.getType<_icl1rfiv.ConversationPage>,
          _is.getType<_icx9bns3.ConversationProjectionView>,
          _is.getType<_i4omaws8.ConversationSnapshot>,
          _is.getType<_irrmkjcu.ConversationStreamEvent>,
          _is.getType<_i6hxcode.ConversationSubscribeRequest>,
          _is.getType<_i7a0mfc5.ConversationSummary>,
          _is.getType<_iflac717.ConversationToolCall>,
          _is.getType<_ic5ojtne.ConversationToolCallView>,
          _is.getType<_i7mmki1w.ConversationTurn>,
          _is.getType<_ir5w321b.ConversationTurnView>,
          _is.getType<_iii6xlqw.ConversationUsage>,
          _is.getType<_ib1rcjiw.CreateConversationLabelRequest>,
          _is.getType<_i4shnjby.CreateConversationRequest>,
          _is.getType<_i71gm7a6.DeleteConversationLabelRequest>,
          _is.getType<_iqsppx3t.DeleteConversationRequest>,
          _is.getType<_iibrmzly.DetachToolCallRequest>,
          _is.getType<_iybdpw96.EditPendingConversationMessageRequest>,
          _is.getType<_i4amghcc.ForkConversationRequest>,
          _is.getType<_ixb0z1tn.GetConversationRequest>,
          _is.getType<_ilyvwvdb.GetTurnRequest>,
          _is.getType<_i8d22946.ListBackgroundWorksRequest>,
          _is.getType<_i7gf0at6.ListConversationLabelsRequest>,
          _is.getType<_it91nt4l.ListConversationMessagesRequest>,
          _is.getType<_itcpel99.ListConversationsRequest>,
          _is.getType<_ii5kz2rj.ListMessageBookmarksRequest>,
          _is.getType<_i7h0nodu.MessageBookmark>,
          _is.getType<_i3vkah52.MessageBookmarkView>,
          _is.getType<_i32k4voa.ProviderAdmission>,
          _is.getType<_ih2np1vh.ProviderAdmissionLock>,
          _is.getType<_i7moywui.ProviderAdmissionReservation>,
          _is.getType<_ido51m94.QueueConversationMessageRequest>,
          _is.getType<_iy526sio.RemovePendingConversationMessageRequest>,
          _is.getType<_iyxy6qz5.RenameConversationLabelRequest>,
          _is.getType<_infbxzxr.ReorderPendingConversationMessageRequest>,
          _is.getType<_ia1pnkb0.RestoreConversationCheckpointRequest>,
          _is.getType<_iajm9iqs.SearchConversationMessagesRequest>,
          _is.getType<_ibcr547f.SetConversationLabelsRequest>,
          _is.getType<_iocu6u94.StartTurnRequest>,
          _is.getType<_iw8le0j7.StartTurnResult>,
          _is.getType<_i4yes7gs.StopBackgroundWorkRequest>,
          _is.getType<_i4cgq7zt.StopConversationRequest>,
          _is.getType<_ir42bm8f.SubmitToolDecisionBatchCall>,
          _is.getType<_itvwh93k.SubmitToolDecisionBatchRequest>,
          _is.getType<_iab6jpet.SubmitToolDecisionBatchResult>,
          _is.getType<_inla43mu.SubmitToolDecisionRequest>,
          _is.getType<_ih4jnnah.TurnSnapshot>,
          _is.getType<_ity1hrw2.UnbookmarkMessageRequest>,
          _is.getType<_ihs4d7mz.UpdateConversationRequest>,
          _is.getType<_i8unm495.UpdateConversationSettingsRequest>,
          _is.getType<_ifinrrle.McpCatalogConnectionOption>,
          _is.getType<_ih7e7tg6.McpCatalogCredentialField>,
          _is.getType<_iuef8xcy.McpCatalogEntry>,
          _is.getType<_i1plf9k0.McpCatalogListing>,
          _is.getType<_i6hg2xtf.CreateMcpServerRequest>,
          _is.getType<_ihyupc89.CreateMcpServerResult>,
          _is.getType<_iabui7vl.DeleteMcpServerRequest>,
          _is.getType<_ilmfigs5.DiscoverMcpServerRequest>,
          _is.getType<_i5i328k3.DiscoverMcpServerResult>,
          _is.getType<_igzjg3pi.DiscoveredMcpTool>,
          _is.getType<_iw1ftww6.McpServerHealth>,
          _is.getType<_ic37m0ag.VerifyMcpServerRequest>,
          _is.getType<_ig6h5o5u.VerifyMcpServerResult>,
          _is.getType<_i8ct1fsr.ApiModel>,
          _is.getType<_ioo5yu9z.ApiModelProvider>,
          _is.getType<_i4akrsd1.CreateModelConnectionRequest>,
          _is.getType<_im8o8464.DeleteModelConnectionRequest>,
          _is.getType<_iuwdkoab.ListModelConnectionsRequest>,
          _is.getType<_i1bpxcgb.ListRecentModelSelectionsRequest>,
          _is.getType<_i926jgxf.ListWorkspaceModelSelectionsRequest>,
          _is.getType<_ikk9qcnz.ModelConnectionView>,
          _is.getType<_il1l34li.ModelSyncResult>,
          _is.getType<_idnhust5.RecentModelSelection>,
          _is.getType<_igm745lu.RecordRecentModelSelectionRequest>,
          _is.getType<_ixyi2mo6.TestAndSyncModelConnectionRequest>,
          _is.getType<_iw5yf4pd.UpdateModelConnectionRequest>,
          _is.getType<_izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest>,
          _is.getType<_ic2lxbsg.VerifyModelConnectionRequest>,
          _is.getType<_ibj3h7po.VerifyModelConnectionResult>,
          _is.getType<_ihf3aqrg.WorkspaceModelConnection>,
          _is.getType<_i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy>,
          _is.getType<_i2zocl9o.WorkspaceModelSelectionView>,
          _is.getType<_ii7xucwd.BeginUploadRequest>,
          _is.getType<_iy4az4cb.BeginUploadResult>,
          _is.getType<_ip871ox8.CompleteUploadRequest>,
          _is.getType<_iae520xs.DeleteObjectRequest>,
          _is.getType<_i99cztt4.GetDownloadRequest>,
          _is.getType<_ip02joz1.GetDownloadResult>,
          _is.getType<_ii2nljpm.ObjectDeletion>,
          _is.getType<_ivy9wxc7.ObjectErrorCode>,
          _is.getType<_i4o8es85.ObjectException>,
          _is.getType<_ino5s3hv.ObjectReference>,
          _is.getType<_is4lmm7s.ObjectResult>,
          _is.getType<_i6zmsyes.ObjectUpload>,
          _is.getType<_i52p5grh.WorkspaceObject>,
          _is.getType<_izb0w3ju.CreateSkillResourceRequest>,
          _is.getType<_if1jjut9.DeleteSkillResourceRequest>,
          _is.getType<_io015z1p.GetSkillResourceRequest>,
          _is.getType<_iur8dzti.ListSkillResourcesRequest>,
          _is.getType<_injkqvvw.SkillResource>,
          _is.getType<_ijpixh1a.SkillResourceView>,
          _is.getType<_i7qp26ki.UpdateSkillResourceRequest>,
          _is.getType<_i0ekjn7l.WorkspaceStreamEnvelope>,
          _is.getType<_i4zgsr0a.WorkspaceStreamEnvelopeKind>,
          _is.getType<_ig40wm3p.WorkspaceSubscribeRequest>,
          _is.getType<_ivj0myfi.RecurringWorkerSchedule>,
          _is.getType<_ifhsy8zv.WorkerCoordinatorLease>,
          _is.getType<_ic7cyfzr.WorkspaceConversationContext>,
          _is.getType<_i887etaa.DuplicateWorkspaceAgentRequest>,
          _is.getType<_i1oaqjf3.DuplicateWorkspaceItemRequest>,
          _is.getType<_io0q4g8e.MutateWorkspaceCredentialRequest>,
          _is.getType<_ipy8xct6.MutateWorkspaceCredentialResponse>,
          _is.getType<_ipvegfbn.PatchWorkspaceStateRequest>,
          _is.getType<_ig93yftz.PatchWorkspaceStateResponse>,
          _is.getType<_ipxnqptw.PutWorkspaceSecretRequest>,
          _is.getType<_iavc361v.PutWorkspaceSecretResponse>,
          _is.getType<_iz7boq8w.ReadWorkspaceStateRequest>,
          _is.getType<_iqk6zto1.ReadWorkspaceStateResponse>,
          _is.getType<_i0456l9b.WorkspaceContentReport>,
          _is.getType<_i6ina439.WorkspaceHistoryPolicyRequest>,
          _is.getType<_iveci0ok.WorkspaceHistoryRestoreRequest>,
          _is.getType<_iolo6w4a.WorkspacePatchOperation>,
          _is.getType<_ihbarnlu.WorkspacePatchOperationKind>,
          _is.getType<_istj5rvl.WorkspaceRecordSummaryRequest>,
          _is.getType<_izw41l59.WorkspaceReferenceRecordRequest>,
          _is.getType<_i25xbz7v.WorkspaceReferenceTableRequest>,
          _is.getType<_ib7agc3j.WorkspaceReferenceTargetRequest>,
          _is.getType<_iqzfyfs9.WorkspaceResource>,
          _is.getType<_i8d1xr9g.WorkspaceResourceKind>,
          _is.getType<_iilez6xa.WorkspaceResourcePage>,
          _is.getType<_i0vhsjed.WorkspaceResourcePageRequest>,
          _is.getType<_ihvrwgom.WorkspaceRevision>,
          _is.getType<_iyjw9v2c.WorkspaceSecret>,
          _is.getType<_iq96p1l9.WorkspaceSecretKind>,
          _is.getType<_ioqbiy3d.WorkspaceSecretScope>,
          _is.getType<_il63fuk7.WorkspaceTrashBatch>,
          _is.getType<_i49vb0x7.WorkspaceTrashRequest>,
          _is.getType<_i00jdb9n.WorkspaceViewMove>,
          _is.getType<_i90blryx.WorkspaceConnectedReadException>,
          _is.getType<_i97j1as2.WorkspaceView>,
          _is.getType<_ihx1e06e.WorkspaceViewListRequest>,
          _is.getType<_io73c0ad.WorkspaceViewSaveRequest>,
          _is.getType<_ib7b2bmq.AcceptWorkspaceInviteRequest>,
          _is.getType<_iyfjt29r.CloudWorkspace>,
          _is.getType<_i1uzipdf.CloudWorkspaceCapabilities>,
          _is.getType<_ixqnubu3.CloudWorkspaceDetail>,
          _is.getType<_ivydga9x.CloudWorkspaceErasureStatus>,
          _is.getType<_ikaytupt.CloudWorkspaceErrorCode>,
          _is.getType<_iq0v59d3.CloudWorkspaceException>,
          _is.getType<_i4buxtw8.CloudWorkspaceInviteSummary>,
          _is.getType<_i3c64tpx.CloudWorkspaceMemberSummary>,
          _is.getType<_iqlfhfv2.CloudWorkspaceSummary>,
          _is.getType<_i2wx1hcz.CreateCloudWorkspaceRequest>,
          _is.getType<_izpvgmoh.DeclineWorkspaceInviteRequest>,
          _is.getType<_irqsg6pc.DeleteCloudWorkspaceRequest>,
          _is.getType<_ik86166c.EraseCloudWorkspaceRequest>,
          _is.getType<_i3slgemv.GetCloudWorkspaceDetailRequest>,
          _is.getType<_iojw3n39.InviteWorkspaceMemberRequest>,
          _is.getType<_i90hckxm.LeaveCloudWorkspaceRequest>,
          _is.getType<_ig64imxt.ListCloudWorkspaceInvitesRequest>,
          _is.getType<_iop4tnuf.ListWorkspaceMembersRequest>,
          _is.getType<_imuwa8ax.PendingWorkspaceInviteSummary>,
          _is.getType<_ioya5p5j.RemoveWorkspaceMemberRequest>,
          _is.getType<_ifsfc78n.RenameCloudWorkspaceRequest>,
          _is.getType<_ivko4e0f.RenewWorkspaceInviteRequest>,
          _is.getType<_iber7w4r.RetryCloudWorkspaceErasureRequest>,
          _is.getType<_iwlbozzh.RevokeWorkspaceInviteRequest>,
          _is.getType<_i7ana9ux.TransferCloudWorkspaceOwnershipRequest>,
          _is.getType<_i2qmz98c.UpdateWorkspaceMemberRoleRequest>,
          _is.getType<_ifp2sq2r.WorkspaceAuditRecord>,
          _is.getType<_iu5zc1k0.WorkspaceErasureRequest>,
          _is.getType<_ivvnnphu.WorkspaceEvent>,
          _is.getType<_ilpykuxc.WorkspaceInvite>,
          _is.getType<_i56tb1yu.WorkspaceMember>,
          _is.getType<_ia614g7d.WorkspaceMutationReceipt>,
          _is.getType<_i0kh9vnq.AccountSummary?>,
          _is.getType<_iczr9u8f.AgentCatalogItem?>,
          _is.getType<_ib4whsrz.AgentCatalogPage?>,
          _is.getType<_i0h0m7az.AgentCatalogStatus?>,
          _is.getType<_icsw3jh1.AgentCatalogType?>,
          _is.getType<_izubbx9m.AgentCatalogVisibility?>,
          _is.getType<_i84solqu.GetAgentResourcesRequest?>,
          _is.getType<_ilueer9m.ListAgentsRequest?>,
          _is.getType<_i76zqh14.BackgroundWorkRecord?>,
          _is.getType<_ikckz8j1.BackgroundWorkView?>,
          _is.getType<_ihrj16d1.BookmarkMessageRequest?>,
          _is.getType<_iarqshx6.CancelTurnRequest?>,
          _is.getType<_ico4fmpw.CloudProviderConsentState?>,
          _is.getType<_icatmm0a.CloudProviderDisclosure?>,
          _is.getType<_iusxzhw9.CloudProviderGrant?>,
          _is.getType<_isyd7s84.CompactConversationRequest?>,
          _is.getType<_ik5xiz1a.ConnectorWrite?>,
          _is.getType<_ialxa16r.ContinueConversationRequest?>,
          _is.getType<_iwrs6sde.ContinueTurnRequest?>,
          _is.getType<_iivijtsr.Conversation?>,
          _is.getType<_iz6esn7o.ConversationErrorCode?>,
          _is.getType<_i77s958n.ConversationEvent?>,
          _is.getType<_i5gn99j4.ConversationEventType?>,
          _is.getType<_i4box1gt.ConversationException?>,
          _is.getType<_iznwbo5b.ConversationExecution?>,
          _is.getType<_ij9w9f8d.ConversationExecutionView?>,
          _is.getType<_iq1eovrr.ConversationJob?>,
          _is.getType<_ifp5ysfq.ConversationLabel?>,
          _is.getType<_ixuinp9e.ConversationLabelAssignment?>,
          _is.getType<_ibysc3rh.ConversationLabelSummary?>,
          _is.getType<_ibea51bx.ConversationMessage?>,
          _is.getType<_iz9vdf0f.ConversationMessageSearchResult?>,
          _is.getType<_iutotoh6.ConversationMessageView?>,
          _is.getType<_iz02ruas.ConversationMutationResult?>,
          _is.getType<_icl1rfiv.ConversationPage?>,
          _is.getType<_icx9bns3.ConversationProjectionView?>,
          _is.getType<_i4omaws8.ConversationSnapshot?>,
          _is.getType<_irrmkjcu.ConversationStreamEvent?>,
          _is.getType<_i6hxcode.ConversationSubscribeRequest?>,
          _is.getType<_i7a0mfc5.ConversationSummary?>,
          _is.getType<_iflac717.ConversationToolCall?>,
          _is.getType<_ic5ojtne.ConversationToolCallView?>,
          _is.getType<_i7mmki1w.ConversationTurn?>,
          _is.getType<_ir5w321b.ConversationTurnView?>,
          _is.getType<_iii6xlqw.ConversationUsage?>,
          _is.getType<_ib1rcjiw.CreateConversationLabelRequest?>,
          _is.getType<_i4shnjby.CreateConversationRequest?>,
          _is.getType<_i71gm7a6.DeleteConversationLabelRequest?>,
          _is.getType<_iqsppx3t.DeleteConversationRequest?>,
          _is.getType<_iibrmzly.DetachToolCallRequest?>,
          _is.getType<_iybdpw96.EditPendingConversationMessageRequest?>,
          _is.getType<_i4amghcc.ForkConversationRequest?>,
          _is.getType<_ixb0z1tn.GetConversationRequest?>,
          _is.getType<_ilyvwvdb.GetTurnRequest?>,
          _is.getType<_i8d22946.ListBackgroundWorksRequest?>,
          _is.getType<_i7gf0at6.ListConversationLabelsRequest?>,
          _is.getType<_it91nt4l.ListConversationMessagesRequest?>,
          _is.getType<_itcpel99.ListConversationsRequest?>,
          _is.getType<_ii5kz2rj.ListMessageBookmarksRequest?>,
          _is.getType<_i7h0nodu.MessageBookmark?>,
          _is.getType<_i3vkah52.MessageBookmarkView?>,
          _is.getType<_i32k4voa.ProviderAdmission?>,
          _is.getType<_ih2np1vh.ProviderAdmissionLock?>,
          _is.getType<_i7moywui.ProviderAdmissionReservation?>,
          _is.getType<_ido51m94.QueueConversationMessageRequest?>,
          _is.getType<_iy526sio.RemovePendingConversationMessageRequest?>,
          _is.getType<_iyxy6qz5.RenameConversationLabelRequest?>,
          _is.getType<_infbxzxr.ReorderPendingConversationMessageRequest?>,
          _is.getType<_ia1pnkb0.RestoreConversationCheckpointRequest?>,
          _is.getType<_iajm9iqs.SearchConversationMessagesRequest?>,
          _is.getType<_ibcr547f.SetConversationLabelsRequest?>,
          _is.getType<_iocu6u94.StartTurnRequest?>,
          _is.getType<_iw8le0j7.StartTurnResult?>,
          _is.getType<_i4yes7gs.StopBackgroundWorkRequest?>,
          _is.getType<_i4cgq7zt.StopConversationRequest?>,
          _is.getType<_ir42bm8f.SubmitToolDecisionBatchCall?>,
          _is.getType<_itvwh93k.SubmitToolDecisionBatchRequest?>,
          _is.getType<_iab6jpet.SubmitToolDecisionBatchResult?>,
          _is.getType<_inla43mu.SubmitToolDecisionRequest?>,
          _is.getType<_ih4jnnah.TurnSnapshot?>,
          _is.getType<_ity1hrw2.UnbookmarkMessageRequest?>,
          _is.getType<_ihs4d7mz.UpdateConversationRequest?>,
          _is.getType<_i8unm495.UpdateConversationSettingsRequest?>,
          _is.getType<_ifinrrle.McpCatalogConnectionOption?>,
          _is.getType<_ih7e7tg6.McpCatalogCredentialField?>,
          _is.getType<_iuef8xcy.McpCatalogEntry?>,
          _is.getType<_i1plf9k0.McpCatalogListing?>,
          _is.getType<_i6hg2xtf.CreateMcpServerRequest?>,
          _is.getType<_ihyupc89.CreateMcpServerResult?>,
          _is.getType<_iabui7vl.DeleteMcpServerRequest?>,
          _is.getType<_ilmfigs5.DiscoverMcpServerRequest?>,
          _is.getType<_i5i328k3.DiscoverMcpServerResult?>,
          _is.getType<_igzjg3pi.DiscoveredMcpTool?>,
          _is.getType<_iw1ftww6.McpServerHealth?>,
          _is.getType<_ic37m0ag.VerifyMcpServerRequest?>,
          _is.getType<_ig6h5o5u.VerifyMcpServerResult?>,
          _is.getType<_i8ct1fsr.ApiModel?>,
          _is.getType<_ioo5yu9z.ApiModelProvider?>,
          _is.getType<_i4akrsd1.CreateModelConnectionRequest?>,
          _is.getType<_im8o8464.DeleteModelConnectionRequest?>,
          _is.getType<_iuwdkoab.ListModelConnectionsRequest?>,
          _is.getType<_i1bpxcgb.ListRecentModelSelectionsRequest?>,
          _is.getType<_i926jgxf.ListWorkspaceModelSelectionsRequest?>,
          _is.getType<_ikk9qcnz.ModelConnectionView?>,
          _is.getType<_il1l34li.ModelSyncResult?>,
          _is.getType<_idnhust5.RecentModelSelection?>,
          _is.getType<_igm745lu.RecordRecentModelSelectionRequest?>,
          _is.getType<_ixyi2mo6.TestAndSyncModelConnectionRequest?>,
          _is.getType<_iw5yf4pd.UpdateModelConnectionRequest?>,
          _is.getType<_izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest?>,
          _is.getType<_ic2lxbsg.VerifyModelConnectionRequest?>,
          _is.getType<_ibj3h7po.VerifyModelConnectionResult?>,
          _is.getType<_ihf3aqrg.WorkspaceModelConnection?>,
          _is.getType<_i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy?>,
          _is.getType<_i2zocl9o.WorkspaceModelSelectionView?>,
          _is.getType<_ii7xucwd.BeginUploadRequest?>,
          _is.getType<_iy4az4cb.BeginUploadResult?>,
          _is.getType<_ip871ox8.CompleteUploadRequest?>,
          _is.getType<_iae520xs.DeleteObjectRequest?>,
          _is.getType<_i99cztt4.GetDownloadRequest?>,
          _is.getType<_ip02joz1.GetDownloadResult?>,
          _is.getType<_ii2nljpm.ObjectDeletion?>,
          _is.getType<_ivy9wxc7.ObjectErrorCode?>,
          _is.getType<_i4o8es85.ObjectException?>,
          _is.getType<_ino5s3hv.ObjectReference?>,
          _is.getType<_is4lmm7s.ObjectResult?>,
          _is.getType<_i6zmsyes.ObjectUpload?>,
          _is.getType<_i52p5grh.WorkspaceObject?>,
          _is.getType<_izb0w3ju.CreateSkillResourceRequest?>,
          _is.getType<_if1jjut9.DeleteSkillResourceRequest?>,
          _is.getType<_io015z1p.GetSkillResourceRequest?>,
          _is.getType<_iur8dzti.ListSkillResourcesRequest?>,
          _is.getType<_injkqvvw.SkillResource?>,
          _is.getType<_ijpixh1a.SkillResourceView?>,
          _is.getType<_i7qp26ki.UpdateSkillResourceRequest?>,
          _is.getType<_i0ekjn7l.WorkspaceStreamEnvelope?>,
          _is.getType<_i4zgsr0a.WorkspaceStreamEnvelopeKind?>,
          _is.getType<_ig40wm3p.WorkspaceSubscribeRequest?>,
          _is.getType<_ivj0myfi.RecurringWorkerSchedule?>,
          _is.getType<_ifhsy8zv.WorkerCoordinatorLease?>,
          _is.getType<_ic7cyfzr.WorkspaceConversationContext?>,
          _is.getType<_i887etaa.DuplicateWorkspaceAgentRequest?>,
          _is.getType<_i1oaqjf3.DuplicateWorkspaceItemRequest?>,
          _is.getType<_io0q4g8e.MutateWorkspaceCredentialRequest?>,
          _is.getType<_ipy8xct6.MutateWorkspaceCredentialResponse?>,
          _is.getType<_ipvegfbn.PatchWorkspaceStateRequest?>,
          _is.getType<_ig93yftz.PatchWorkspaceStateResponse?>,
          _is.getType<_ipxnqptw.PutWorkspaceSecretRequest?>,
          _is.getType<_iavc361v.PutWorkspaceSecretResponse?>,
          _is.getType<_iz7boq8w.ReadWorkspaceStateRequest?>,
          _is.getType<_iqk6zto1.ReadWorkspaceStateResponse?>,
          _is.getType<_i0456l9b.WorkspaceContentReport?>,
          _is.getType<_i6ina439.WorkspaceHistoryPolicyRequest?>,
          _is.getType<_iveci0ok.WorkspaceHistoryRestoreRequest?>,
          _is.getType<_iolo6w4a.WorkspacePatchOperation?>,
          _is.getType<_ihbarnlu.WorkspacePatchOperationKind?>,
          _is.getType<_istj5rvl.WorkspaceRecordSummaryRequest?>,
          _is.getType<_izw41l59.WorkspaceReferenceRecordRequest?>,
          _is.getType<_i25xbz7v.WorkspaceReferenceTableRequest?>,
          _is.getType<_ib7agc3j.WorkspaceReferenceTargetRequest?>,
          _is.getType<_iqzfyfs9.WorkspaceResource?>,
          _is.getType<_i8d1xr9g.WorkspaceResourceKind?>,
          _is.getType<_iilez6xa.WorkspaceResourcePage?>,
          _is.getType<_i0vhsjed.WorkspaceResourcePageRequest?>,
          _is.getType<_ihvrwgom.WorkspaceRevision?>,
          _is.getType<_iyjw9v2c.WorkspaceSecret?>,
          _is.getType<_iq96p1l9.WorkspaceSecretKind?>,
          _is.getType<_ioqbiy3d.WorkspaceSecretScope?>,
          _is.getType<_il63fuk7.WorkspaceTrashBatch?>,
          _is.getType<_i49vb0x7.WorkspaceTrashRequest?>,
          _is.getType<_i00jdb9n.WorkspaceViewMove?>,
          _is.getType<_i90blryx.WorkspaceConnectedReadException?>,
          _is.getType<_i97j1as2.WorkspaceView?>,
          _is.getType<_ihx1e06e.WorkspaceViewListRequest?>,
          _is.getType<_io73c0ad.WorkspaceViewSaveRequest?>,
          _is.getType<_ib7b2bmq.AcceptWorkspaceInviteRequest?>,
          _is.getType<_iyfjt29r.CloudWorkspace?>,
          _is.getType<_i1uzipdf.CloudWorkspaceCapabilities?>,
          _is.getType<_ixqnubu3.CloudWorkspaceDetail?>,
          _is.getType<_ivydga9x.CloudWorkspaceErasureStatus?>,
          _is.getType<_ikaytupt.CloudWorkspaceErrorCode?>,
          _is.getType<_iq0v59d3.CloudWorkspaceException?>,
          _is.getType<_i4buxtw8.CloudWorkspaceInviteSummary?>,
          _is.getType<_i3c64tpx.CloudWorkspaceMemberSummary?>,
          _is.getType<_iqlfhfv2.CloudWorkspaceSummary?>,
          _is.getType<_i2wx1hcz.CreateCloudWorkspaceRequest?>,
          _is.getType<_izpvgmoh.DeclineWorkspaceInviteRequest?>,
          _is.getType<_irqsg6pc.DeleteCloudWorkspaceRequest?>,
          _is.getType<_ik86166c.EraseCloudWorkspaceRequest?>,
          _is.getType<_i3slgemv.GetCloudWorkspaceDetailRequest?>,
          _is.getType<_iojw3n39.InviteWorkspaceMemberRequest?>,
          _is.getType<_i90hckxm.LeaveCloudWorkspaceRequest?>,
          _is.getType<_ig64imxt.ListCloudWorkspaceInvitesRequest?>,
          _is.getType<_iop4tnuf.ListWorkspaceMembersRequest?>,
          _is.getType<_imuwa8ax.PendingWorkspaceInviteSummary?>,
          _is.getType<_ioya5p5j.RemoveWorkspaceMemberRequest?>,
          _is.getType<_ifsfc78n.RenameCloudWorkspaceRequest?>,
          _is.getType<_ivko4e0f.RenewWorkspaceInviteRequest?>,
          _is.getType<_iber7w4r.RetryCloudWorkspaceErasureRequest?>,
          _is.getType<_iwlbozzh.RevokeWorkspaceInviteRequest?>,
          _is.getType<_i7ana9ux.TransferCloudWorkspaceOwnershipRequest?>,
          _is.getType<_i2qmz98c.UpdateWorkspaceMemberRoleRequest?>,
          _is.getType<_ifp2sq2r.WorkspaceAuditRecord?>,
          _is.getType<_iu5zc1k0.WorkspaceErasureRequest?>,
          _is.getType<_ivvnnphu.WorkspaceEvent?>,
          _is.getType<_ilpykuxc.WorkspaceInvite?>,
          _is.getType<_i56tb1yu.WorkspaceMember?>,
          _is.getType<_ia614g7d.WorkspaceMutationReceipt?>,
          _is.getType<List<_iczr9u8f.AgentCatalogItem>>,
          _is.getType<List<String>>,
          _is.getType<List<String>?>,
          _is.getType<List<_ic5ojtne.ConversationToolCallView>>,
          _is.getType<List<_i7a0mfc5.ConversationSummary>>,
          _is.getType<List<_iutotoh6.ConversationMessageView>>,
          _is.getType<List<_ibysc3rh.ConversationLabelSummary>>,
          _is.getType<List<_ibysc3rh.ConversationLabelSummary>?>,
          _is.getType<List<int>>,
          _is.getType<List<int>?>,
          _is.getType<List<_ir42bm8f.SubmitToolDecisionBatchCall>>,
          _is.getType<List<_ih7e7tg6.McpCatalogCredentialField>>,
          _is.getType<List<_ifinrrle.McpCatalogConnectionOption>>,
          _is.getType<List<_igzjg3pi.DiscoveredMcpTool>>,
          _is.getType<Map<String, String>>,
          _is.getType<List<_iolo6w4a.WorkspacePatchOperation>>,
          _is.getType<List<_i00jdb9n.WorkspaceViewMove>>,
          _is.getType<List<_i00jdb9n.WorkspaceViewMove>?>,
          _is.getType<List<_iqzfyfs9.WorkspaceResource>>,
          _is.getType<List<_i0vhsjed.WorkspaceResourcePageRequest>>,
          _is.getType<List<_iilez6xa.WorkspaceResourcePage>>,
          _is.getType<List<_ivvnnphu.WorkspaceEvent>>,
          _is.getType<List<_ixyz6pla.WorkspaceResource>>,
          _is.getType<List<_itibmfuz.ConversationSummary>>,
          _is.getType<List<_il2ljt3z.ConversationLabelSummary>>,
          _is.getType<List<_icvgm34f.ConversationMessageView>>,
          _is.getType<List<_iiqbx0k7.MessageBookmarkView>>,
          _is.getType<List<_inj3grkb.ConversationMessageSearchResult>>,
          _is.getType<List<_idn3a4nr.BackgroundWorkView>>,
          _is.getType<List<_ii9o7wlj.McpCatalogListing>>,
          _is.getType<List<_ifmbbpx3.ApiModelProvider>>,
          _is.getType<List<_il9jpql1.ApiModel>>,
          _is.getType<List<_imf0a6vt.ModelConnectionView>>,
          _is.getType<List<_ipmnqqs6.WorkspaceModelSelectionView>>,
          _is.getType<List<String>>,
          _is.getType<List<_i8gs5y5r.SkillResourceView>>,
          _is.getType<List<_i7rt6swg.WorkspaceView>>,
          _is.getType<List<_iyxk4tde.CloudWorkspaceSummary>>,
          _is.getType<List<_i0azczsv.PendingWorkspaceInviteSummary>>,
          _is.getType<List<_i7tlx5z8.CloudWorkspaceMemberSummary>>,
          _is.getType<List<_i78h3alq.CloudWorkspaceInviteSummary>>,
          _is.getType<List<_ii5ucqby.CloudWorkspaceErasureStatus>>,
        ],
        modules: const [
          _iacs.Protocol.new,
          _iais.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'AccountSummary',
          'AgentCatalogItem',
          'AgentCatalogPage',
          'AgentCatalogStatus',
          'AgentCatalogType',
          'AgentCatalogVisibility',
          'GetAgentResourcesRequest',
          'ListAgentsRequest',
          'BackgroundWorkRecord',
          'BackgroundWorkView',
          'BookmarkMessageRequest',
          'CancelTurnRequest',
          'CloudProviderConsentState',
          'CloudProviderDisclosure',
          'CloudProviderGrant',
          'CompactConversationRequest',
          'ConnectorWrite',
          'ContinueConversationRequest',
          'ContinueTurnRequest',
          'Conversation',
          'ConversationErrorCode',
          'ConversationEvent',
          'ConversationEventType',
          'ConversationException',
          'ConversationExecution',
          'ConversationExecutionView',
          'ConversationJob',
          'ConversationLabel',
          'ConversationLabelAssignment',
          'ConversationLabelSummary',
          'ConversationMessage',
          'ConversationMessageSearchResult',
          'ConversationMessageView',
          'ConversationMutationResult',
          'ConversationPage',
          'ConversationProjectionView',
          'ConversationSnapshot',
          'ConversationStreamEvent',
          'ConversationSubscribeRequest',
          'ConversationSummary',
          'ConversationToolCall',
          'ConversationToolCallView',
          'ConversationTurn',
          'ConversationTurnView',
          'ConversationUsage',
          'CreateConversationLabelRequest',
          'CreateConversationRequest',
          'DeleteConversationLabelRequest',
          'DeleteConversationRequest',
          'DetachToolCallRequest',
          'EditPendingConversationMessageRequest',
          'ForkConversationRequest',
          'GetConversationRequest',
          'GetTurnRequest',
          'ListBackgroundWorksRequest',
          'ListConversationLabelsRequest',
          'ListConversationMessagesRequest',
          'ListConversationsRequest',
          'ListMessageBookmarksRequest',
          'MessageBookmark',
          'MessageBookmarkView',
          'ProviderAdmission',
          'ProviderAdmissionLock',
          'ProviderAdmissionReservation',
          'QueueConversationMessageRequest',
          'RemovePendingConversationMessageRequest',
          'RenameConversationLabelRequest',
          'ReorderPendingConversationMessageRequest',
          'RestoreConversationCheckpointRequest',
          'SearchConversationMessagesRequest',
          'SetConversationLabelsRequest',
          'StartTurnRequest',
          'StartTurnResult',
          'StopBackgroundWorkRequest',
          'StopConversationRequest',
          'SubmitToolDecisionBatchCall',
          'SubmitToolDecisionBatchRequest',
          'SubmitToolDecisionBatchResult',
          'SubmitToolDecisionRequest',
          'TurnSnapshot',
          'UnbookmarkMessageRequest',
          'UpdateConversationRequest',
          'UpdateConversationSettingsRequest',
          'McpCatalogConnectionOption',
          'McpCatalogCredentialField',
          'McpCatalogEntry',
          'McpCatalogListing',
          'CreateMcpServerRequest',
          'CreateMcpServerResult',
          'DeleteMcpServerRequest',
          'DiscoverMcpServerRequest',
          'DiscoverMcpServerResult',
          'DiscoveredMcpTool',
          'McpServerHealth',
          'VerifyMcpServerRequest',
          'VerifyMcpServerResult',
          'ApiModel',
          'ApiModelProvider',
          'CreateModelConnectionRequest',
          'DeleteModelConnectionRequest',
          'ListModelConnectionsRequest',
          'ListRecentModelSelectionsRequest',
          'ListWorkspaceModelSelectionsRequest',
          'ModelConnectionView',
          'ModelSyncResult',
          'RecentModelSelection',
          'RecordRecentModelSelectionRequest',
          'TestAndSyncModelConnectionRequest',
          'UpdateModelConnectionRequest',
          'UpdateWorkspaceModelSelectionPolicyRequest',
          'VerifyModelConnectionRequest',
          'VerifyModelConnectionResult',
          'WorkspaceModelConnection',
          'WorkspaceModelSelectionToolSamplingPolicy',
          'WorkspaceModelSelectionView',
          'BeginUploadRequest',
          'BeginUploadResult',
          'CompleteUploadRequest',
          'DeleteObjectRequest',
          'GetDownloadRequest',
          'GetDownloadResult',
          'ObjectDeletion',
          'ObjectErrorCode',
          'ObjectException',
          'ObjectReference',
          'ObjectResult',
          'ObjectUpload',
          'WorkspaceObject',
          'CreateSkillResourceRequest',
          'DeleteSkillResourceRequest',
          'GetSkillResourceRequest',
          'ListSkillResourcesRequest',
          'SkillResource',
          'SkillResourceView',
          'UpdateSkillResourceRequest',
          'WorkspaceStreamEnvelope',
          'WorkspaceStreamEnvelopeKind',
          'WorkspaceSubscribeRequest',
          'RecurringWorkerSchedule',
          'WorkerCoordinatorLease',
          'WorkspaceConversationContext',
          'DuplicateWorkspaceAgentRequest',
          'DuplicateWorkspaceItemRequest',
          'MutateWorkspaceCredentialRequest',
          'MutateWorkspaceCredentialResponse',
          'PatchWorkspaceStateRequest',
          'PatchWorkspaceStateResponse',
          'PutWorkspaceSecretRequest',
          'PutWorkspaceSecretResponse',
          'ReadWorkspaceStateRequest',
          'ReadWorkspaceStateResponse',
          'WorkspaceContentReport',
          'WorkspaceHistoryPolicyRequest',
          'WorkspaceHistoryRestoreRequest',
          'WorkspacePatchOperation',
          'WorkspacePatchOperationKind',
          'WorkspaceRecordSummaryRequest',
          'WorkspaceReferenceRecordRequest',
          'WorkspaceReferenceTableRequest',
          'WorkspaceReferenceTargetRequest',
          'WorkspaceResource',
          'WorkspaceResourceKind',
          'WorkspaceResourcePage',
          'WorkspaceResourcePageRequest',
          'WorkspaceRevision',
          'WorkspaceSecret',
          'WorkspaceSecretKind',
          'WorkspaceSecretScope',
          'WorkspaceTrashBatch',
          'WorkspaceTrashRequest',
          'WorkspaceViewMove',
          'WorkspaceConnectedReadException',
          'WorkspaceView',
          'WorkspaceViewListRequest',
          'WorkspaceViewSaveRequest',
          'AcceptWorkspaceInviteRequest',
          'CloudWorkspace',
          'CloudWorkspaceCapabilities',
          'CloudWorkspaceDetail',
          'CloudWorkspaceErasureStatus',
          'CloudWorkspaceErrorCode',
          'CloudWorkspaceException',
          'CloudWorkspaceInviteSummary',
          'CloudWorkspaceMemberSummary',
          'CloudWorkspaceSummary',
          'CreateCloudWorkspaceRequest',
          'DeclineWorkspaceInviteRequest',
          'DeleteCloudWorkspaceRequest',
          'EraseCloudWorkspaceRequest',
          'GetCloudWorkspaceDetailRequest',
          'InviteWorkspaceMemberRequest',
          'LeaveCloudWorkspaceRequest',
          'ListCloudWorkspaceInvitesRequest',
          'ListWorkspaceMembersRequest',
          'PendingWorkspaceInviteSummary',
          'RemoveWorkspaceMemberRequest',
          'RenameCloudWorkspaceRequest',
          'RenewWorkspaceInviteRequest',
          'RetryCloudWorkspaceErasureRequest',
          'RevokeWorkspaceInviteRequest',
          'TransferCloudWorkspaceOwnershipRequest',
          'UpdateWorkspaceMemberRoleRequest',
          'WorkspaceAuditRecord',
          'WorkspaceErasureRequest',
          'WorkspaceEvent',
          'WorkspaceInvite',
          'WorkspaceMember',
          'WorkspaceMutationReceipt',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'api_model',
      dartName: 'ApiModel',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'providerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'modelId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'limitContext',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'limitOutput',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'modalitiesInput',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'modalitiesOutput',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'family',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'costInput',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'costCacheRead',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'costOutput',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'openWeights',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'supportsReasoning',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'reasoningOptionsJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'isCanonical',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'supportsPriorityMode',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'supportsToolCalls',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'api_model_provider_model_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'providerId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'modelId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'api_model_provider',
      dartName: 'ApiModelProvider',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'providerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'type',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'url',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'documentationUrl',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'api_model_provider_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'providerId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'background_work_record',
      dartName: 'BackgroundWorkRecord',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationToolCallId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'originatingMessageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'toolCallId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'toolKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'runtimeServerId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'statusPreview',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'resultContent',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'resultByteLength',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'errorCode',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'background_work_record_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'background_work_record_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'background_work_record_fk_2',
          columns: ['conversationToolCallId'],
          referenceTable: 'conversation_tool_call',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'background_work_record_fk_3',
          columns: ['originatingMessageId'],
          referenceTable: 'conversation_message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.setNull,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'background_work_record_workspace_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'background_work_record_call_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationToolCallId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'cloud_provider_consent_state',
      dartName: 'CloudProviderConsentState',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'cloud_provider_consent_state_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'cloud_provider_consent_state_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'cloud_provider_grant',
      dartName: 'CloudProviderGrant',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'routeRevision',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'scopeRevision',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'recipient',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'revokedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'cloud_provider_grant_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'cloud_provider_grant_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'revokedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'cloud_workspace',
      dartName: 'CloudWorkspace',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ownerUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'erasureRequestedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'connector_write',
      dartName: 'ConnectorWrite',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'operationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestDigest',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'outcome',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'statusCode',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'connector_write_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'connector_write_operation_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'operationId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'connector_write_digest_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestDigest',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation',
      dartName: 'Conversation',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'isPinned',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'toolAccessMode',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'default\'',
        ),
        _isp.ColumnDefinition(
          name: 'modelId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'reasoningConfigJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'taskBrief',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'parentConversationStableId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'projectionRevision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '1',
        ),
        _isp.ColumnDefinition(
          name: 'eventSequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'executionState',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'idle\'',
        ),
        _isp.ColumnDefinition(
          name: 'activeExecutionId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'activeCompactionCheckpointId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'forkSourceConversationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'forkSourceTitle',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'forkThroughMessageId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'forkMaterializedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_workspace_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_workspace_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'updatedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_workspace_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_fork_source_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'forkSourceConversationId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_event',
      dartName: 'ConversationEvent',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'eventId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:ConversationEventType',
        ),
        _isp.ColumnDefinition(
          name: 'payloadJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_event_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_event_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_event_sequence_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sequence',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_event_workspace_event_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'eventId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_execution',
      dartName: 'ConversationExecution',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'settingsJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'claimedMessageIdsJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'assistantMessageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'attempt',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdByUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'terminalAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_execution_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_execution_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_execution_workspace_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_execution_conversation_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_job',
      dartName: 'ConversationJob',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerGrantId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'sharingConsentRequired',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'turnId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'payloadJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'attempt',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'maxAttempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'availableAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'leaseOwner',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'leaseToken',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'leaseExpiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'checkpointJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'lastErrorCode',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_job_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_job_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_job_fk_2',
          columns: ['turnId'],
          referenceTable: 'conversation_turn',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_job_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_job_claim_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'availableAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'leaseExpiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_job_turn_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'turnId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_label',
      dartName: 'ConversationLabel',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'normalizedName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_label_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_label_workspace_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_label_workspace_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'normalizedName',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_label_assignment',
      dartName: 'ConversationLabelAssignment',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'labelId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_label_assignment_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_label_assignment_fk_1',
          columns: ['labelId'],
          referenceTable: 'conversation_label',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_label_assignment_fk_2',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_label_assignment_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'labelId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_label_assignment_filter_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'labelId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_message',
      dartName: 'ConversationMessage',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerGrantId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'sharingConsentRequired',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'turnId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'content',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'metadataJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'pendingOrder',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'pendingAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'compactedThroughMessageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_message_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_message_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_message_fk_2',
          columns: ['turnId'],
          referenceTable: 'conversation_turn',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_message_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_message_order_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_message_turn_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'turnId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_message_workspace_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_tool_call',
      dartName: 'ConversationToolCall',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'turnId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'messageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'argumentsJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'argumentsDigest',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userFacingDescription',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'backgroundEligible',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'backgroundWorkStableId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'childConversationStableId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'decision',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'decisionByUserId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'decisionAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'resultJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_tool_call_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_tool_call_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_tool_call_fk_2',
          columns: ['turnId'],
          referenceTable: 'conversation_turn',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_tool_call_fk_3',
          columns: ['messageId'],
          referenceTable: 'conversation_message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_tool_call_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_tool_call_turn_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'turnId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_turn',
      dartName: 'ConversationTurn',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerGrantId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'sharingConsentRequired',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'additionalProviderGrantIds',
          columnType: _isp.ColumnType.json,
          isNullable: true,
          dartType: 'List<int>?',
        ),
        _isp.ColumnDefinition(
          name: 'additionalSharingConsentRequired',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'initiatorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userMessageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'assistantMessageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'acceptedSequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'cancellationRequestedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'terminalAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_turn_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_turn_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_turn_fk_2',
          columns: ['userMessageId'],
          referenceTable: 'conversation_message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_turn_fk_3',
          columns: ['assistantMessageId'],
          referenceTable: 'conversation_message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_turn_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_turn_conversation_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'conversation_turn_workspace_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'conversation_usage',
      dartName: 'ConversationUsage',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'turnId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'inputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'outputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'totalTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_usage_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_usage_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'conversation_usage_fk_2',
          columns: ['turnId'],
          referenceTable: 'conversation_turn',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'conversation_usage_turn_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'turnId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'mcp_catalog_entry',
      dartName: 'McpCatalogEntry',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'catalogId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'url',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'transport',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isEnabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'optionsJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'mcp_catalog_entry_catalog_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'catalogId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'mcp_catalog_entry_enabled_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'isEnabled',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'message_bookmark',
      dartName: 'MessageBookmark',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'messageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'messageStableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'contentSnapshot',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'roleSnapshot',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'messageCreatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'message_bookmark_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'message_bookmark_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'message_bookmark_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'messageId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'message_bookmark_workspace_user_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'object_deletion',
      dartName: 'ObjectDeletion',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'objectId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'objectKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expectedRevision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'requestedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'completedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'cleanupGeneration',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'uploadCleanupVerifiedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'uploadCleanupVerifiedGeneration',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'uploadCleanupVerifiedExpiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'uploadCleanupVerifiedRegistrationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'attempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'availableAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'lastError',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'object_deletion_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'object_deletion_fk_1',
          columns: ['objectId'],
          referenceTable: 'workspace_object',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'object_deletion_object_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'objectId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'object_deletion_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'object_deletion_pending_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'completedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'object_reference',
      dartName: 'ObjectReference',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'objectId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'messageId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'object_reference_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'object_reference_fk_1',
          columns: ['objectId'],
          referenceTable: 'workspace_object',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'object_reference_fk_2',
          columns: ['messageId'],
          referenceTable: 'conversation_message',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'object_reference_message_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'messageId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'objectId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'object_reference_live_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'objectId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'deletedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'object_upload',
      dartName: 'ObjectUpload',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'objectId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'gatewayRegistrationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'gatewayRegistrationState',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'registered\'',
        ),
        _isp.ColumnDefinition(
          name: 'signingReservationCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'completedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'object_upload_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'object_upload_fk_1',
          columns: ['objectId'],
          referenceTable: 'workspace_object',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'object_upload_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'actorUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'object_upload_object_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'objectId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'object_upload_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'completedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'provider_admission',
      dartName: 'ProviderAdmission',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'jobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'leaseToken',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'provider_admission_fk_0',
          columns: ['jobId'],
          referenceTable: 'conversation_job',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'provider_admission_fk_1',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'provider_admission_workspace_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'provider_admission_lock',
      dartName: 'ProviderAdmissionLock',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'provider_admission_lock_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'provider_admission_reservation',
      dartName: 'ProviderAdmissionReservation',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'jobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'leaseToken',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'provider_admission_reservation_fk_0',
          columns: ['jobId'],
          referenceTable: 'conversation_job',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'provider_admission_reservation_fk_1',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'provider_admission_reservation_job_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'jobId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'provider_admission_reservation_active_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'recent_model_selection',
      dartName: 'RecentModelSelection',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'selectionId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'selectedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'recent_model_selection_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'recent_model_selection_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'selectionId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'recent_model_selection_order_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'selectedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'selectionId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'recurring_worker_schedule',
      dartName: 'RecurringWorkerSchedule',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workerKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'nextRunAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'runToken',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'leaderFencingToken',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'runLeaseExpiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'recurring_worker_schedule_worker_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workerKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'recurring_worker_schedule_due_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'nextRunAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'runLeaseExpiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'skill_resource',
      dartName: 'SkillResource',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'skillId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'slug',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'content',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'skill_resource_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'skill_resource_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'skill_resource_parent_slug_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'skillId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'slug',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'skill_resource_active_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'skillId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'deletedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'worker_coordinator_lease',
      dartName: 'WorkerCoordinatorLease',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ownerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'fencingToken',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'worker_coordinator_lease_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_audit_record',
      dartName: 'WorkspaceAuditRecord',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'operation',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'targetKind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'targetId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_audit_record_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_audit_record_workspace_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sequence',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_content_report',
      dartName: 'WorkspaceContentReport',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'reportId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'resourceKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:WorkspaceResourceKind',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'tableId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'reporterUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'submittedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'reviewerUserId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'reviewedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_content_report_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_content_report_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'reportId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_content_report_status_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'submittedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_conversation_context',
      dartName: 'WorkspaceConversationContext',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'selectionJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_conversation_context_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_conversation_context_fk_1',
          columns: ['conversationId'],
          referenceTable: 'conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_conversation_context_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_conversation_context_order_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'actorUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_erasure_request',
      dartName: 'WorkspaceErasureRequest',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ownerUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'completedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'failureReason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_erasure_owner_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ownerUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_erasure_workspace_state_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'state',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_event',
      dartName: 'WorkspaceEvent',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'eventId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'resourceKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payloadJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'publishedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_event_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_event_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'eventId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_event_sequence_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sequence',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_event_outbox_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publishedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_invite',
      dartName: 'WorkspaceInvite',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'email',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'normalizedEmail',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'invitedByUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'acceptedByUserId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'acceptedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'declinedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'revokedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'pendingKey',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_invite_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_invite_pending_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pendingKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_invite_email_state_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'normalizedEmail',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'acceptedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'declinedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'revokedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_member',
      dartName: 'WorkspaceMember',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'removedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_member_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_member_workspace_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_member_user_removed_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'removedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_model_connection',
      dartName: 'WorkspaceModelConnection',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'connectionId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'providerId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'url',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'keySuffix',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'hasSecret',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_model_connection_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_model_connection_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'connectionId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_model_connection_active_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'deletedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_model_selection_tool_sampling_policy',
      dartName: 'WorkspaceModelSelectionToolSamplingPolicy',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'connectionId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'modelId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'toolSamplingPolicy',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName:
              'workspace_model_selection_tool_sampling_policy_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'connectionId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'modelId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_mutation_receipt',
      dartName: 'WorkspaceMutationReceipt',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'scopeKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'endpoint',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'requestHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'responseJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_mutation_receipt_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_mutation_receipt_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'actorUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'scopeKey',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'endpoint',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_mutation_receipt_workspace_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_object',
      dartName: 'WorkspaceObject',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'objectKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'displayName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mimeType',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sizeBytes',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'checksumSha256',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_object_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_object_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'objectKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_object_scope_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'deletedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_resource',
      dartName: 'WorkspaceResource',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'resourceKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:WorkspaceResourceKind',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_resource_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceKind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'workspace_resource_page_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceKind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'updatedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_revision',
      dartName: 'WorkspaceRevision',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'resourceKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:WorkspaceResourceKind',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'capturedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'actorUserId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'aiInvolved',
          columnType: _isp.ColumnType.boolean,
          isNullable: true,
          dartType: 'bool?',
        ),
        _isp.ColumnDefinition(
          name: 'operation',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_revision_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceKind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'revision',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_secret',
      dartName: 'WorkspaceSecret',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'secretKind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:WorkspaceSecretKind',
        ),
        _isp.ColumnDefinition(
          name: 'scope',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:WorkspaceSecretScope',
        ),
        _isp.ColumnDefinition(
          name: 'ownerUserId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'resourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ciphertext',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'authenticationTag',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'algorithm',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'displaySuffix',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_secret_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'secretKind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'scope',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ownerUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'resourceId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_trash_batch',
      dartName: 'WorkspaceTrashBatch',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'batchId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'targetJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'membersJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'restoredAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'restoredResultJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_trash_identity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'batchId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'workspace_view',
      dartName: 'WorkspaceView',
      schema: 'public',
      module: 'auravibes',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'workspaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'stableId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'history',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'workspace_view_fk_0',
          columns: ['workspaceId'],
          referenceTable: 'cloud_workspace',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'workspace_view_stable_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'workspaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stableId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _i0kh9vnq.AccountSummary) {
      return _i0kh9vnq.AccountSummary.fromJson(data) as T;
    }
    if (t == _iczr9u8f.AgentCatalogItem) {
      return _iczr9u8f.AgentCatalogItem.fromJson(data) as T;
    }
    if (t == _ib4whsrz.AgentCatalogPage) {
      return _ib4whsrz.AgentCatalogPage.fromJson(data) as T;
    }
    if (t == _i0h0m7az.AgentCatalogStatus) {
      return _i0h0m7az.AgentCatalogStatus.fromJson(data) as T;
    }
    if (t == _icsw3jh1.AgentCatalogType) {
      return _icsw3jh1.AgentCatalogType.fromJson(data) as T;
    }
    if (t == _izubbx9m.AgentCatalogVisibility) {
      return _izubbx9m.AgentCatalogVisibility.fromJson(data) as T;
    }
    if (t == _i84solqu.GetAgentResourcesRequest) {
      return _i84solqu.GetAgentResourcesRequest.fromJson(data) as T;
    }
    if (t == _ilueer9m.ListAgentsRequest) {
      return _ilueer9m.ListAgentsRequest.fromJson(data) as T;
    }
    if (t == _i76zqh14.BackgroundWorkRecord) {
      return _i76zqh14.BackgroundWorkRecord.fromJson(data) as T;
    }
    if (t == _ikckz8j1.BackgroundWorkView) {
      return _ikckz8j1.BackgroundWorkView.fromJson(data) as T;
    }
    if (t == _ihrj16d1.BookmarkMessageRequest) {
      return _ihrj16d1.BookmarkMessageRequest.fromJson(data) as T;
    }
    if (t == _iarqshx6.CancelTurnRequest) {
      return _iarqshx6.CancelTurnRequest.fromJson(data) as T;
    }
    if (t == _ico4fmpw.CloudProviderConsentState) {
      return _ico4fmpw.CloudProviderConsentState.fromJson(data) as T;
    }
    if (t == _icatmm0a.CloudProviderDisclosure) {
      return _icatmm0a.CloudProviderDisclosure.fromJson(data) as T;
    }
    if (t == _iusxzhw9.CloudProviderGrant) {
      return _iusxzhw9.CloudProviderGrant.fromJson(data) as T;
    }
    if (t == _isyd7s84.CompactConversationRequest) {
      return _isyd7s84.CompactConversationRequest.fromJson(data) as T;
    }
    if (t == _ik5xiz1a.ConnectorWrite) {
      return _ik5xiz1a.ConnectorWrite.fromJson(data) as T;
    }
    if (t == _ialxa16r.ContinueConversationRequest) {
      return _ialxa16r.ContinueConversationRequest.fromJson(data) as T;
    }
    if (t == _iwrs6sde.ContinueTurnRequest) {
      return _iwrs6sde.ContinueTurnRequest.fromJson(data) as T;
    }
    if (t == _iivijtsr.Conversation) {
      return _iivijtsr.Conversation.fromJson(data) as T;
    }
    if (t == _iz6esn7o.ConversationErrorCode) {
      return _iz6esn7o.ConversationErrorCode.fromJson(data) as T;
    }
    if (t == _i77s958n.ConversationEvent) {
      return _i77s958n.ConversationEvent.fromJson(data) as T;
    }
    if (t == _i5gn99j4.ConversationEventType) {
      return _i5gn99j4.ConversationEventType.fromJson(data) as T;
    }
    if (t == _i4box1gt.ConversationException) {
      return _i4box1gt.ConversationException.fromJson(data) as T;
    }
    if (t == _iznwbo5b.ConversationExecution) {
      return _iznwbo5b.ConversationExecution.fromJson(data) as T;
    }
    if (t == _ij9w9f8d.ConversationExecutionView) {
      return _ij9w9f8d.ConversationExecutionView.fromJson(data) as T;
    }
    if (t == _iq1eovrr.ConversationJob) {
      return _iq1eovrr.ConversationJob.fromJson(data) as T;
    }
    if (t == _ifp5ysfq.ConversationLabel) {
      return _ifp5ysfq.ConversationLabel.fromJson(data) as T;
    }
    if (t == _ixuinp9e.ConversationLabelAssignment) {
      return _ixuinp9e.ConversationLabelAssignment.fromJson(data) as T;
    }
    if (t == _ibysc3rh.ConversationLabelSummary) {
      return _ibysc3rh.ConversationLabelSummary.fromJson(data) as T;
    }
    if (t == _ibea51bx.ConversationMessage) {
      return _ibea51bx.ConversationMessage.fromJson(data) as T;
    }
    if (t == _iz9vdf0f.ConversationMessageSearchResult) {
      return _iz9vdf0f.ConversationMessageSearchResult.fromJson(data) as T;
    }
    if (t == _iutotoh6.ConversationMessageView) {
      return _iutotoh6.ConversationMessageView.fromJson(data) as T;
    }
    if (t == _iz02ruas.ConversationMutationResult) {
      return _iz02ruas.ConversationMutationResult.fromJson(data) as T;
    }
    if (t == _icl1rfiv.ConversationPage) {
      return _icl1rfiv.ConversationPage.fromJson(data) as T;
    }
    if (t == _icx9bns3.ConversationProjectionView) {
      return _icx9bns3.ConversationProjectionView.fromJson(data) as T;
    }
    if (t == _i4omaws8.ConversationSnapshot) {
      return _i4omaws8.ConversationSnapshot.fromJson(data) as T;
    }
    if (t == _irrmkjcu.ConversationStreamEvent) {
      return _irrmkjcu.ConversationStreamEvent.fromJson(data) as T;
    }
    if (t == _i6hxcode.ConversationSubscribeRequest) {
      return _i6hxcode.ConversationSubscribeRequest.fromJson(data) as T;
    }
    if (t == _i7a0mfc5.ConversationSummary) {
      return _i7a0mfc5.ConversationSummary.fromJson(data) as T;
    }
    if (t == _iflac717.ConversationToolCall) {
      return _iflac717.ConversationToolCall.fromJson(data) as T;
    }
    if (t == _ic5ojtne.ConversationToolCallView) {
      return _ic5ojtne.ConversationToolCallView.fromJson(data) as T;
    }
    if (t == _i7mmki1w.ConversationTurn) {
      return _i7mmki1w.ConversationTurn.fromJson(data) as T;
    }
    if (t == _ir5w321b.ConversationTurnView) {
      return _ir5w321b.ConversationTurnView.fromJson(data) as T;
    }
    if (t == _iii6xlqw.ConversationUsage) {
      return _iii6xlqw.ConversationUsage.fromJson(data) as T;
    }
    if (t == _ib1rcjiw.CreateConversationLabelRequest) {
      return _ib1rcjiw.CreateConversationLabelRequest.fromJson(data) as T;
    }
    if (t == _i4shnjby.CreateConversationRequest) {
      return _i4shnjby.CreateConversationRequest.fromJson(data) as T;
    }
    if (t == _i71gm7a6.DeleteConversationLabelRequest) {
      return _i71gm7a6.DeleteConversationLabelRequest.fromJson(data) as T;
    }
    if (t == _iqsppx3t.DeleteConversationRequest) {
      return _iqsppx3t.DeleteConversationRequest.fromJson(data) as T;
    }
    if (t == _iibrmzly.DetachToolCallRequest) {
      return _iibrmzly.DetachToolCallRequest.fromJson(data) as T;
    }
    if (t == _iybdpw96.EditPendingConversationMessageRequest) {
      return _iybdpw96.EditPendingConversationMessageRequest.fromJson(data)
          as T;
    }
    if (t == _i4amghcc.ForkConversationRequest) {
      return _i4amghcc.ForkConversationRequest.fromJson(data) as T;
    }
    if (t == _ixb0z1tn.GetConversationRequest) {
      return _ixb0z1tn.GetConversationRequest.fromJson(data) as T;
    }
    if (t == _ilyvwvdb.GetTurnRequest) {
      return _ilyvwvdb.GetTurnRequest.fromJson(data) as T;
    }
    if (t == _i8d22946.ListBackgroundWorksRequest) {
      return _i8d22946.ListBackgroundWorksRequest.fromJson(data) as T;
    }
    if (t == _i7gf0at6.ListConversationLabelsRequest) {
      return _i7gf0at6.ListConversationLabelsRequest.fromJson(data) as T;
    }
    if (t == _it91nt4l.ListConversationMessagesRequest) {
      return _it91nt4l.ListConversationMessagesRequest.fromJson(data) as T;
    }
    if (t == _itcpel99.ListConversationsRequest) {
      return _itcpel99.ListConversationsRequest.fromJson(data) as T;
    }
    if (t == _ii5kz2rj.ListMessageBookmarksRequest) {
      return _ii5kz2rj.ListMessageBookmarksRequest.fromJson(data) as T;
    }
    if (t == _i7h0nodu.MessageBookmark) {
      return _i7h0nodu.MessageBookmark.fromJson(data) as T;
    }
    if (t == _i3vkah52.MessageBookmarkView) {
      return _i3vkah52.MessageBookmarkView.fromJson(data) as T;
    }
    if (t == _i32k4voa.ProviderAdmission) {
      return _i32k4voa.ProviderAdmission.fromJson(data) as T;
    }
    if (t == _ih2np1vh.ProviderAdmissionLock) {
      return _ih2np1vh.ProviderAdmissionLock.fromJson(data) as T;
    }
    if (t == _i7moywui.ProviderAdmissionReservation) {
      return _i7moywui.ProviderAdmissionReservation.fromJson(data) as T;
    }
    if (t == _ido51m94.QueueConversationMessageRequest) {
      return _ido51m94.QueueConversationMessageRequest.fromJson(data) as T;
    }
    if (t == _iy526sio.RemovePendingConversationMessageRequest) {
      return _iy526sio.RemovePendingConversationMessageRequest.fromJson(data)
          as T;
    }
    if (t == _iyxy6qz5.RenameConversationLabelRequest) {
      return _iyxy6qz5.RenameConversationLabelRequest.fromJson(data) as T;
    }
    if (t == _infbxzxr.ReorderPendingConversationMessageRequest) {
      return _infbxzxr.ReorderPendingConversationMessageRequest.fromJson(data)
          as T;
    }
    if (t == _ia1pnkb0.RestoreConversationCheckpointRequest) {
      return _ia1pnkb0.RestoreConversationCheckpointRequest.fromJson(data) as T;
    }
    if (t == _iajm9iqs.SearchConversationMessagesRequest) {
      return _iajm9iqs.SearchConversationMessagesRequest.fromJson(data) as T;
    }
    if (t == _ibcr547f.SetConversationLabelsRequest) {
      return _ibcr547f.SetConversationLabelsRequest.fromJson(data) as T;
    }
    if (t == _iocu6u94.StartTurnRequest) {
      return _iocu6u94.StartTurnRequest.fromJson(data) as T;
    }
    if (t == _iw8le0j7.StartTurnResult) {
      return _iw8le0j7.StartTurnResult.fromJson(data) as T;
    }
    if (t == _i4yes7gs.StopBackgroundWorkRequest) {
      return _i4yes7gs.StopBackgroundWorkRequest.fromJson(data) as T;
    }
    if (t == _i4cgq7zt.StopConversationRequest) {
      return _i4cgq7zt.StopConversationRequest.fromJson(data) as T;
    }
    if (t == _ir42bm8f.SubmitToolDecisionBatchCall) {
      return _ir42bm8f.SubmitToolDecisionBatchCall.fromJson(data) as T;
    }
    if (t == _itvwh93k.SubmitToolDecisionBatchRequest) {
      return _itvwh93k.SubmitToolDecisionBatchRequest.fromJson(data) as T;
    }
    if (t == _iab6jpet.SubmitToolDecisionBatchResult) {
      return _iab6jpet.SubmitToolDecisionBatchResult.fromJson(data) as T;
    }
    if (t == _inla43mu.SubmitToolDecisionRequest) {
      return _inla43mu.SubmitToolDecisionRequest.fromJson(data) as T;
    }
    if (t == _ih4jnnah.TurnSnapshot) {
      return _ih4jnnah.TurnSnapshot.fromJson(data) as T;
    }
    if (t == _ity1hrw2.UnbookmarkMessageRequest) {
      return _ity1hrw2.UnbookmarkMessageRequest.fromJson(data) as T;
    }
    if (t == _ihs4d7mz.UpdateConversationRequest) {
      return _ihs4d7mz.UpdateConversationRequest.fromJson(data) as T;
    }
    if (t == _i8unm495.UpdateConversationSettingsRequest) {
      return _i8unm495.UpdateConversationSettingsRequest.fromJson(data) as T;
    }
    if (t == _ifinrrle.McpCatalogConnectionOption) {
      return _ifinrrle.McpCatalogConnectionOption.fromJson(data) as T;
    }
    if (t == _ih7e7tg6.McpCatalogCredentialField) {
      return _ih7e7tg6.McpCatalogCredentialField.fromJson(data) as T;
    }
    if (t == _iuef8xcy.McpCatalogEntry) {
      return _iuef8xcy.McpCatalogEntry.fromJson(data) as T;
    }
    if (t == _i1plf9k0.McpCatalogListing) {
      return _i1plf9k0.McpCatalogListing.fromJson(data) as T;
    }
    if (t == _i6hg2xtf.CreateMcpServerRequest) {
      return _i6hg2xtf.CreateMcpServerRequest.fromJson(data) as T;
    }
    if (t == _ihyupc89.CreateMcpServerResult) {
      return _ihyupc89.CreateMcpServerResult.fromJson(data) as T;
    }
    if (t == _iabui7vl.DeleteMcpServerRequest) {
      return _iabui7vl.DeleteMcpServerRequest.fromJson(data) as T;
    }
    if (t == _ilmfigs5.DiscoverMcpServerRequest) {
      return _ilmfigs5.DiscoverMcpServerRequest.fromJson(data) as T;
    }
    if (t == _i5i328k3.DiscoverMcpServerResult) {
      return _i5i328k3.DiscoverMcpServerResult.fromJson(data) as T;
    }
    if (t == _igzjg3pi.DiscoveredMcpTool) {
      return _igzjg3pi.DiscoveredMcpTool.fromJson(data) as T;
    }
    if (t == _iw1ftww6.McpServerHealth) {
      return _iw1ftww6.McpServerHealth.fromJson(data) as T;
    }
    if (t == _ic37m0ag.VerifyMcpServerRequest) {
      return _ic37m0ag.VerifyMcpServerRequest.fromJson(data) as T;
    }
    if (t == _ig6h5o5u.VerifyMcpServerResult) {
      return _ig6h5o5u.VerifyMcpServerResult.fromJson(data) as T;
    }
    if (t == _i8ct1fsr.ApiModel) {
      return _i8ct1fsr.ApiModel.fromJson(data) as T;
    }
    if (t == _ioo5yu9z.ApiModelProvider) {
      return _ioo5yu9z.ApiModelProvider.fromJson(data) as T;
    }
    if (t == _i4akrsd1.CreateModelConnectionRequest) {
      return _i4akrsd1.CreateModelConnectionRequest.fromJson(data) as T;
    }
    if (t == _im8o8464.DeleteModelConnectionRequest) {
      return _im8o8464.DeleteModelConnectionRequest.fromJson(data) as T;
    }
    if (t == _iuwdkoab.ListModelConnectionsRequest) {
      return _iuwdkoab.ListModelConnectionsRequest.fromJson(data) as T;
    }
    if (t == _i1bpxcgb.ListRecentModelSelectionsRequest) {
      return _i1bpxcgb.ListRecentModelSelectionsRequest.fromJson(data) as T;
    }
    if (t == _i926jgxf.ListWorkspaceModelSelectionsRequest) {
      return _i926jgxf.ListWorkspaceModelSelectionsRequest.fromJson(data) as T;
    }
    if (t == _ikk9qcnz.ModelConnectionView) {
      return _ikk9qcnz.ModelConnectionView.fromJson(data) as T;
    }
    if (t == _il1l34li.ModelSyncResult) {
      return _il1l34li.ModelSyncResult.fromJson(data) as T;
    }
    if (t == _idnhust5.RecentModelSelection) {
      return _idnhust5.RecentModelSelection.fromJson(data) as T;
    }
    if (t == _igm745lu.RecordRecentModelSelectionRequest) {
      return _igm745lu.RecordRecentModelSelectionRequest.fromJson(data) as T;
    }
    if (t == _ixyi2mo6.TestAndSyncModelConnectionRequest) {
      return _ixyi2mo6.TestAndSyncModelConnectionRequest.fromJson(data) as T;
    }
    if (t == _iw5yf4pd.UpdateModelConnectionRequest) {
      return _iw5yf4pd.UpdateModelConnectionRequest.fromJson(data) as T;
    }
    if (t == _izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest) {
      return _izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest.fromJson(data)
          as T;
    }
    if (t == _ic2lxbsg.VerifyModelConnectionRequest) {
      return _ic2lxbsg.VerifyModelConnectionRequest.fromJson(data) as T;
    }
    if (t == _ibj3h7po.VerifyModelConnectionResult) {
      return _ibj3h7po.VerifyModelConnectionResult.fromJson(data) as T;
    }
    if (t == _ihf3aqrg.WorkspaceModelConnection) {
      return _ihf3aqrg.WorkspaceModelConnection.fromJson(data) as T;
    }
    if (t == _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy) {
      return _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy.fromJson(data)
          as T;
    }
    if (t == _i2zocl9o.WorkspaceModelSelectionView) {
      return _i2zocl9o.WorkspaceModelSelectionView.fromJson(data) as T;
    }
    if (t == _ii7xucwd.BeginUploadRequest) {
      return _ii7xucwd.BeginUploadRequest.fromJson(data) as T;
    }
    if (t == _iy4az4cb.BeginUploadResult) {
      return _iy4az4cb.BeginUploadResult.fromJson(data) as T;
    }
    if (t == _ip871ox8.CompleteUploadRequest) {
      return _ip871ox8.CompleteUploadRequest.fromJson(data) as T;
    }
    if (t == _iae520xs.DeleteObjectRequest) {
      return _iae520xs.DeleteObjectRequest.fromJson(data) as T;
    }
    if (t == _i99cztt4.GetDownloadRequest) {
      return _i99cztt4.GetDownloadRequest.fromJson(data) as T;
    }
    if (t == _ip02joz1.GetDownloadResult) {
      return _ip02joz1.GetDownloadResult.fromJson(data) as T;
    }
    if (t == _ii2nljpm.ObjectDeletion) {
      return _ii2nljpm.ObjectDeletion.fromJson(data) as T;
    }
    if (t == _ivy9wxc7.ObjectErrorCode) {
      return _ivy9wxc7.ObjectErrorCode.fromJson(data) as T;
    }
    if (t == _i4o8es85.ObjectException) {
      return _i4o8es85.ObjectException.fromJson(data) as T;
    }
    if (t == _ino5s3hv.ObjectReference) {
      return _ino5s3hv.ObjectReference.fromJson(data) as T;
    }
    if (t == _is4lmm7s.ObjectResult) {
      return _is4lmm7s.ObjectResult.fromJson(data) as T;
    }
    if (t == _i6zmsyes.ObjectUpload) {
      return _i6zmsyes.ObjectUpload.fromJson(data) as T;
    }
    if (t == _i52p5grh.WorkspaceObject) {
      return _i52p5grh.WorkspaceObject.fromJson(data) as T;
    }
    if (t == _izb0w3ju.CreateSkillResourceRequest) {
      return _izb0w3ju.CreateSkillResourceRequest.fromJson(data) as T;
    }
    if (t == _if1jjut9.DeleteSkillResourceRequest) {
      return _if1jjut9.DeleteSkillResourceRequest.fromJson(data) as T;
    }
    if (t == _io015z1p.GetSkillResourceRequest) {
      return _io015z1p.GetSkillResourceRequest.fromJson(data) as T;
    }
    if (t == _iur8dzti.ListSkillResourcesRequest) {
      return _iur8dzti.ListSkillResourcesRequest.fromJson(data) as T;
    }
    if (t == _injkqvvw.SkillResource) {
      return _injkqvvw.SkillResource.fromJson(data) as T;
    }
    if (t == _ijpixh1a.SkillResourceView) {
      return _ijpixh1a.SkillResourceView.fromJson(data) as T;
    }
    if (t == _i7qp26ki.UpdateSkillResourceRequest) {
      return _i7qp26ki.UpdateSkillResourceRequest.fromJson(data) as T;
    }
    if (t == _i0ekjn7l.WorkspaceStreamEnvelope) {
      return _i0ekjn7l.WorkspaceStreamEnvelope.fromJson(data) as T;
    }
    if (t == _i4zgsr0a.WorkspaceStreamEnvelopeKind) {
      return _i4zgsr0a.WorkspaceStreamEnvelopeKind.fromJson(data) as T;
    }
    if (t == _ig40wm3p.WorkspaceSubscribeRequest) {
      return _ig40wm3p.WorkspaceSubscribeRequest.fromJson(data) as T;
    }
    if (t == _ivj0myfi.RecurringWorkerSchedule) {
      return _ivj0myfi.RecurringWorkerSchedule.fromJson(data) as T;
    }
    if (t == _ifhsy8zv.WorkerCoordinatorLease) {
      return _ifhsy8zv.WorkerCoordinatorLease.fromJson(data) as T;
    }
    if (t == _ic7cyfzr.WorkspaceConversationContext) {
      return _ic7cyfzr.WorkspaceConversationContext.fromJson(data) as T;
    }
    if (t == _i887etaa.DuplicateWorkspaceAgentRequest) {
      return _i887etaa.DuplicateWorkspaceAgentRequest.fromJson(data) as T;
    }
    if (t == _i1oaqjf3.DuplicateWorkspaceItemRequest) {
      return _i1oaqjf3.DuplicateWorkspaceItemRequest.fromJson(data) as T;
    }
    if (t == _io0q4g8e.MutateWorkspaceCredentialRequest) {
      return _io0q4g8e.MutateWorkspaceCredentialRequest.fromJson(data) as T;
    }
    if (t == _ipy8xct6.MutateWorkspaceCredentialResponse) {
      return _ipy8xct6.MutateWorkspaceCredentialResponse.fromJson(data) as T;
    }
    if (t == _ipvegfbn.PatchWorkspaceStateRequest) {
      return _ipvegfbn.PatchWorkspaceStateRequest.fromJson(data) as T;
    }
    if (t == _ig93yftz.PatchWorkspaceStateResponse) {
      return _ig93yftz.PatchWorkspaceStateResponse.fromJson(data) as T;
    }
    if (t == _ipxnqptw.PutWorkspaceSecretRequest) {
      return _ipxnqptw.PutWorkspaceSecretRequest.fromJson(data) as T;
    }
    if (t == _iavc361v.PutWorkspaceSecretResponse) {
      return _iavc361v.PutWorkspaceSecretResponse.fromJson(data) as T;
    }
    if (t == _iz7boq8w.ReadWorkspaceStateRequest) {
      return _iz7boq8w.ReadWorkspaceStateRequest.fromJson(data) as T;
    }
    if (t == _iqk6zto1.ReadWorkspaceStateResponse) {
      return _iqk6zto1.ReadWorkspaceStateResponse.fromJson(data) as T;
    }
    if (t == _i0456l9b.WorkspaceContentReport) {
      return _i0456l9b.WorkspaceContentReport.fromJson(data) as T;
    }
    if (t == _i6ina439.WorkspaceHistoryPolicyRequest) {
      return _i6ina439.WorkspaceHistoryPolicyRequest.fromJson(data) as T;
    }
    if (t == _iveci0ok.WorkspaceHistoryRestoreRequest) {
      return _iveci0ok.WorkspaceHistoryRestoreRequest.fromJson(data) as T;
    }
    if (t == _iolo6w4a.WorkspacePatchOperation) {
      return _iolo6w4a.WorkspacePatchOperation.fromJson(data) as T;
    }
    if (t == _ihbarnlu.WorkspacePatchOperationKind) {
      return _ihbarnlu.WorkspacePatchOperationKind.fromJson(data) as T;
    }
    if (t == _istj5rvl.WorkspaceRecordSummaryRequest) {
      return _istj5rvl.WorkspaceRecordSummaryRequest.fromJson(data) as T;
    }
    if (t == _izw41l59.WorkspaceReferenceRecordRequest) {
      return _izw41l59.WorkspaceReferenceRecordRequest.fromJson(data) as T;
    }
    if (t == _i25xbz7v.WorkspaceReferenceTableRequest) {
      return _i25xbz7v.WorkspaceReferenceTableRequest.fromJson(data) as T;
    }
    if (t == _ib7agc3j.WorkspaceReferenceTargetRequest) {
      return _ib7agc3j.WorkspaceReferenceTargetRequest.fromJson(data) as T;
    }
    if (t == _iqzfyfs9.WorkspaceResource) {
      return _iqzfyfs9.WorkspaceResource.fromJson(data) as T;
    }
    if (t == _i8d1xr9g.WorkspaceResourceKind) {
      return _i8d1xr9g.WorkspaceResourceKind.fromJson(data) as T;
    }
    if (t == _iilez6xa.WorkspaceResourcePage) {
      return _iilez6xa.WorkspaceResourcePage.fromJson(data) as T;
    }
    if (t == _i0vhsjed.WorkspaceResourcePageRequest) {
      return _i0vhsjed.WorkspaceResourcePageRequest.fromJson(data) as T;
    }
    if (t == _ihvrwgom.WorkspaceRevision) {
      return _ihvrwgom.WorkspaceRevision.fromJson(data) as T;
    }
    if (t == _iyjw9v2c.WorkspaceSecret) {
      return _iyjw9v2c.WorkspaceSecret.fromJson(data) as T;
    }
    if (t == _iq96p1l9.WorkspaceSecretKind) {
      return _iq96p1l9.WorkspaceSecretKind.fromJson(data) as T;
    }
    if (t == _ioqbiy3d.WorkspaceSecretScope) {
      return _ioqbiy3d.WorkspaceSecretScope.fromJson(data) as T;
    }
    if (t == _il63fuk7.WorkspaceTrashBatch) {
      return _il63fuk7.WorkspaceTrashBatch.fromJson(data) as T;
    }
    if (t == _i49vb0x7.WorkspaceTrashRequest) {
      return _i49vb0x7.WorkspaceTrashRequest.fromJson(data) as T;
    }
    if (t == _i00jdb9n.WorkspaceViewMove) {
      return _i00jdb9n.WorkspaceViewMove.fromJson(data) as T;
    }
    if (t == _i90blryx.WorkspaceConnectedReadException) {
      return _i90blryx.WorkspaceConnectedReadException.fromJson(data) as T;
    }
    if (t == _i97j1as2.WorkspaceView) {
      return _i97j1as2.WorkspaceView.fromJson(data) as T;
    }
    if (t == _ihx1e06e.WorkspaceViewListRequest) {
      return _ihx1e06e.WorkspaceViewListRequest.fromJson(data) as T;
    }
    if (t == _io73c0ad.WorkspaceViewSaveRequest) {
      return _io73c0ad.WorkspaceViewSaveRequest.fromJson(data) as T;
    }
    if (t == _ib7b2bmq.AcceptWorkspaceInviteRequest) {
      return _ib7b2bmq.AcceptWorkspaceInviteRequest.fromJson(data) as T;
    }
    if (t == _iyfjt29r.CloudWorkspace) {
      return _iyfjt29r.CloudWorkspace.fromJson(data) as T;
    }
    if (t == _i1uzipdf.CloudWorkspaceCapabilities) {
      return _i1uzipdf.CloudWorkspaceCapabilities.fromJson(data) as T;
    }
    if (t == _ixqnubu3.CloudWorkspaceDetail) {
      return _ixqnubu3.CloudWorkspaceDetail.fromJson(data) as T;
    }
    if (t == _ivydga9x.CloudWorkspaceErasureStatus) {
      return _ivydga9x.CloudWorkspaceErasureStatus.fromJson(data) as T;
    }
    if (t == _ikaytupt.CloudWorkspaceErrorCode) {
      return _ikaytupt.CloudWorkspaceErrorCode.fromJson(data) as T;
    }
    if (t == _iq0v59d3.CloudWorkspaceException) {
      return _iq0v59d3.CloudWorkspaceException.fromJson(data) as T;
    }
    if (t == _i4buxtw8.CloudWorkspaceInviteSummary) {
      return _i4buxtw8.CloudWorkspaceInviteSummary.fromJson(data) as T;
    }
    if (t == _i3c64tpx.CloudWorkspaceMemberSummary) {
      return _i3c64tpx.CloudWorkspaceMemberSummary.fromJson(data) as T;
    }
    if (t == _iqlfhfv2.CloudWorkspaceSummary) {
      return _iqlfhfv2.CloudWorkspaceSummary.fromJson(data) as T;
    }
    if (t == _i2wx1hcz.CreateCloudWorkspaceRequest) {
      return _i2wx1hcz.CreateCloudWorkspaceRequest.fromJson(data) as T;
    }
    if (t == _izpvgmoh.DeclineWorkspaceInviteRequest) {
      return _izpvgmoh.DeclineWorkspaceInviteRequest.fromJson(data) as T;
    }
    if (t == _irqsg6pc.DeleteCloudWorkspaceRequest) {
      return _irqsg6pc.DeleteCloudWorkspaceRequest.fromJson(data) as T;
    }
    if (t == _ik86166c.EraseCloudWorkspaceRequest) {
      return _ik86166c.EraseCloudWorkspaceRequest.fromJson(data) as T;
    }
    if (t == _i3slgemv.GetCloudWorkspaceDetailRequest) {
      return _i3slgemv.GetCloudWorkspaceDetailRequest.fromJson(data) as T;
    }
    if (t == _iojw3n39.InviteWorkspaceMemberRequest) {
      return _iojw3n39.InviteWorkspaceMemberRequest.fromJson(data) as T;
    }
    if (t == _i90hckxm.LeaveCloudWorkspaceRequest) {
      return _i90hckxm.LeaveCloudWorkspaceRequest.fromJson(data) as T;
    }
    if (t == _ig64imxt.ListCloudWorkspaceInvitesRequest) {
      return _ig64imxt.ListCloudWorkspaceInvitesRequest.fromJson(data) as T;
    }
    if (t == _iop4tnuf.ListWorkspaceMembersRequest) {
      return _iop4tnuf.ListWorkspaceMembersRequest.fromJson(data) as T;
    }
    if (t == _imuwa8ax.PendingWorkspaceInviteSummary) {
      return _imuwa8ax.PendingWorkspaceInviteSummary.fromJson(data) as T;
    }
    if (t == _ioya5p5j.RemoveWorkspaceMemberRequest) {
      return _ioya5p5j.RemoveWorkspaceMemberRequest.fromJson(data) as T;
    }
    if (t == _ifsfc78n.RenameCloudWorkspaceRequest) {
      return _ifsfc78n.RenameCloudWorkspaceRequest.fromJson(data) as T;
    }
    if (t == _ivko4e0f.RenewWorkspaceInviteRequest) {
      return _ivko4e0f.RenewWorkspaceInviteRequest.fromJson(data) as T;
    }
    if (t == _iber7w4r.RetryCloudWorkspaceErasureRequest) {
      return _iber7w4r.RetryCloudWorkspaceErasureRequest.fromJson(data) as T;
    }
    if (t == _iwlbozzh.RevokeWorkspaceInviteRequest) {
      return _iwlbozzh.RevokeWorkspaceInviteRequest.fromJson(data) as T;
    }
    if (t == _i7ana9ux.TransferCloudWorkspaceOwnershipRequest) {
      return _i7ana9ux.TransferCloudWorkspaceOwnershipRequest.fromJson(data)
          as T;
    }
    if (t == _i2qmz98c.UpdateWorkspaceMemberRoleRequest) {
      return _i2qmz98c.UpdateWorkspaceMemberRoleRequest.fromJson(data) as T;
    }
    if (t == _ifp2sq2r.WorkspaceAuditRecord) {
      return _ifp2sq2r.WorkspaceAuditRecord.fromJson(data) as T;
    }
    if (t == _iu5zc1k0.WorkspaceErasureRequest) {
      return _iu5zc1k0.WorkspaceErasureRequest.fromJson(data) as T;
    }
    if (t == _ivvnnphu.WorkspaceEvent) {
      return _ivvnnphu.WorkspaceEvent.fromJson(data) as T;
    }
    if (t == _ilpykuxc.WorkspaceInvite) {
      return _ilpykuxc.WorkspaceInvite.fromJson(data) as T;
    }
    if (t == _i56tb1yu.WorkspaceMember) {
      return _i56tb1yu.WorkspaceMember.fromJson(data) as T;
    }
    if (t == _ia614g7d.WorkspaceMutationReceipt) {
      return _ia614g7d.WorkspaceMutationReceipt.fromJson(data) as T;
    }
    if (t == _is.getType<_i0kh9vnq.AccountSummary?>()) {
      return (data != null ? _i0kh9vnq.AccountSummary.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iczr9u8f.AgentCatalogItem?>()) {
      return (data != null ? _iczr9u8f.AgentCatalogItem.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ib4whsrz.AgentCatalogPage?>()) {
      return (data != null ? _ib4whsrz.AgentCatalogPage.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i0h0m7az.AgentCatalogStatus?>()) {
      return (data != null ? _i0h0m7az.AgentCatalogStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icsw3jh1.AgentCatalogType?>()) {
      return (data != null ? _icsw3jh1.AgentCatalogType.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izubbx9m.AgentCatalogVisibility?>()) {
      return (data != null
              ? _izubbx9m.AgentCatalogVisibility.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i84solqu.GetAgentResourcesRequest?>()) {
      return (data != null
              ? _i84solqu.GetAgentResourcesRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ilueer9m.ListAgentsRequest?>()) {
      return (data != null ? _ilueer9m.ListAgentsRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i76zqh14.BackgroundWorkRecord?>()) {
      return (data != null
              ? _i76zqh14.BackgroundWorkRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ikckz8j1.BackgroundWorkView?>()) {
      return (data != null ? _ikckz8j1.BackgroundWorkView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ihrj16d1.BookmarkMessageRequest?>()) {
      return (data != null
              ? _ihrj16d1.BookmarkMessageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iarqshx6.CancelTurnRequest?>()) {
      return (data != null ? _iarqshx6.CancelTurnRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ico4fmpw.CloudProviderConsentState?>()) {
      return (data != null
              ? _ico4fmpw.CloudProviderConsentState.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_icatmm0a.CloudProviderDisclosure?>()) {
      return (data != null
              ? _icatmm0a.CloudProviderDisclosure.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iusxzhw9.CloudProviderGrant?>()) {
      return (data != null ? _iusxzhw9.CloudProviderGrant.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isyd7s84.CompactConversationRequest?>()) {
      return (data != null
              ? _isyd7s84.CompactConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ik5xiz1a.ConnectorWrite?>()) {
      return (data != null ? _ik5xiz1a.ConnectorWrite.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ialxa16r.ContinueConversationRequest?>()) {
      return (data != null
              ? _ialxa16r.ContinueConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iwrs6sde.ContinueTurnRequest?>()) {
      return (data != null
              ? _iwrs6sde.ContinueTurnRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iivijtsr.Conversation?>()) {
      return (data != null ? _iivijtsr.Conversation.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz6esn7o.ConversationErrorCode?>()) {
      return (data != null
              ? _iz6esn7o.ConversationErrorCode.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i77s958n.ConversationEvent?>()) {
      return (data != null ? _i77s958n.ConversationEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i5gn99j4.ConversationEventType?>()) {
      return (data != null
              ? _i5gn99j4.ConversationEventType.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4box1gt.ConversationException?>()) {
      return (data != null
              ? _i4box1gt.ConversationException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iznwbo5b.ConversationExecution?>()) {
      return (data != null
              ? _iznwbo5b.ConversationExecution.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ij9w9f8d.ConversationExecutionView?>()) {
      return (data != null
              ? _ij9w9f8d.ConversationExecutionView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iq1eovrr.ConversationJob?>()) {
      return (data != null ? _iq1eovrr.ConversationJob.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ifp5ysfq.ConversationLabel?>()) {
      return (data != null ? _ifp5ysfq.ConversationLabel.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixuinp9e.ConversationLabelAssignment?>()) {
      return (data != null
              ? _ixuinp9e.ConversationLabelAssignment.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ibysc3rh.ConversationLabelSummary?>()) {
      return (data != null
              ? _ibysc3rh.ConversationLabelSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ibea51bx.ConversationMessage?>()) {
      return (data != null
              ? _ibea51bx.ConversationMessage.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iz9vdf0f.ConversationMessageSearchResult?>()) {
      return (data != null
              ? _iz9vdf0f.ConversationMessageSearchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iutotoh6.ConversationMessageView?>()) {
      return (data != null
              ? _iutotoh6.ConversationMessageView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iz02ruas.ConversationMutationResult?>()) {
      return (data != null
              ? _iz02ruas.ConversationMutationResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_icl1rfiv.ConversationPage?>()) {
      return (data != null ? _icl1rfiv.ConversationPage.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icx9bns3.ConversationProjectionView?>()) {
      return (data != null
              ? _icx9bns3.ConversationProjectionView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4omaws8.ConversationSnapshot?>()) {
      return (data != null
              ? _i4omaws8.ConversationSnapshot.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_irrmkjcu.ConversationStreamEvent?>()) {
      return (data != null
              ? _irrmkjcu.ConversationStreamEvent.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i6hxcode.ConversationSubscribeRequest?>()) {
      return (data != null
              ? _i6hxcode.ConversationSubscribeRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7a0mfc5.ConversationSummary?>()) {
      return (data != null
              ? _i7a0mfc5.ConversationSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iflac717.ConversationToolCall?>()) {
      return (data != null
              ? _iflac717.ConversationToolCall.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ic5ojtne.ConversationToolCallView?>()) {
      return (data != null
              ? _ic5ojtne.ConversationToolCallView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7mmki1w.ConversationTurn?>()) {
      return (data != null ? _i7mmki1w.ConversationTurn.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ir5w321b.ConversationTurnView?>()) {
      return (data != null
              ? _ir5w321b.ConversationTurnView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iii6xlqw.ConversationUsage?>()) {
      return (data != null ? _iii6xlqw.ConversationUsage.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ib1rcjiw.CreateConversationLabelRequest?>()) {
      return (data != null
              ? _ib1rcjiw.CreateConversationLabelRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4shnjby.CreateConversationRequest?>()) {
      return (data != null
              ? _i4shnjby.CreateConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i71gm7a6.DeleteConversationLabelRequest?>()) {
      return (data != null
              ? _i71gm7a6.DeleteConversationLabelRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iqsppx3t.DeleteConversationRequest?>()) {
      return (data != null
              ? _iqsppx3t.DeleteConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iibrmzly.DetachToolCallRequest?>()) {
      return (data != null
              ? _iibrmzly.DetachToolCallRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iybdpw96.EditPendingConversationMessageRequest?>()) {
      return (data != null
              ? _iybdpw96.EditPendingConversationMessageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4amghcc.ForkConversationRequest?>()) {
      return (data != null
              ? _i4amghcc.ForkConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixb0z1tn.GetConversationRequest?>()) {
      return (data != null
              ? _ixb0z1tn.GetConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ilyvwvdb.GetTurnRequest?>()) {
      return (data != null ? _ilyvwvdb.GetTurnRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i8d22946.ListBackgroundWorksRequest?>()) {
      return (data != null
              ? _i8d22946.ListBackgroundWorksRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7gf0at6.ListConversationLabelsRequest?>()) {
      return (data != null
              ? _i7gf0at6.ListConversationLabelsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_it91nt4l.ListConversationMessagesRequest?>()) {
      return (data != null
              ? _it91nt4l.ListConversationMessagesRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_itcpel99.ListConversationsRequest?>()) {
      return (data != null
              ? _itcpel99.ListConversationsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ii5kz2rj.ListMessageBookmarksRequest?>()) {
      return (data != null
              ? _ii5kz2rj.ListMessageBookmarksRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7h0nodu.MessageBookmark?>()) {
      return (data != null ? _i7h0nodu.MessageBookmark.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3vkah52.MessageBookmarkView?>()) {
      return (data != null
              ? _i3vkah52.MessageBookmarkView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i32k4voa.ProviderAdmission?>()) {
      return (data != null ? _i32k4voa.ProviderAdmission.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ih2np1vh.ProviderAdmissionLock?>()) {
      return (data != null
              ? _ih2np1vh.ProviderAdmissionLock.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7moywui.ProviderAdmissionReservation?>()) {
      return (data != null
              ? _i7moywui.ProviderAdmissionReservation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ido51m94.QueueConversationMessageRequest?>()) {
      return (data != null
              ? _ido51m94.QueueConversationMessageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t ==
        _is.getType<_iy526sio.RemovePendingConversationMessageRequest?>()) {
      return (data != null
              ? _iy526sio.RemovePendingConversationMessageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iyxy6qz5.RenameConversationLabelRequest?>()) {
      return (data != null
              ? _iyxy6qz5.RenameConversationLabelRequest.fromJson(data)
              : null)
          as T;
    }
    if (t ==
        _is.getType<_infbxzxr.ReorderPendingConversationMessageRequest?>()) {
      return (data != null
              ? _infbxzxr.ReorderPendingConversationMessageRequest.fromJson(
                  data,
                )
              : null)
          as T;
    }
    if (t == _is.getType<_ia1pnkb0.RestoreConversationCheckpointRequest?>()) {
      return (data != null
              ? _ia1pnkb0.RestoreConversationCheckpointRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iajm9iqs.SearchConversationMessagesRequest?>()) {
      return (data != null
              ? _iajm9iqs.SearchConversationMessagesRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ibcr547f.SetConversationLabelsRequest?>()) {
      return (data != null
              ? _ibcr547f.SetConversationLabelsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iocu6u94.StartTurnRequest?>()) {
      return (data != null ? _iocu6u94.StartTurnRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iw8le0j7.StartTurnResult?>()) {
      return (data != null ? _iw8le0j7.StartTurnResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4yes7gs.StopBackgroundWorkRequest?>()) {
      return (data != null
              ? _i4yes7gs.StopBackgroundWorkRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4cgq7zt.StopConversationRequest?>()) {
      return (data != null
              ? _i4cgq7zt.StopConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ir42bm8f.SubmitToolDecisionBatchCall?>()) {
      return (data != null
              ? _ir42bm8f.SubmitToolDecisionBatchCall.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_itvwh93k.SubmitToolDecisionBatchRequest?>()) {
      return (data != null
              ? _itvwh93k.SubmitToolDecisionBatchRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iab6jpet.SubmitToolDecisionBatchResult?>()) {
      return (data != null
              ? _iab6jpet.SubmitToolDecisionBatchResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_inla43mu.SubmitToolDecisionRequest?>()) {
      return (data != null
              ? _inla43mu.SubmitToolDecisionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ih4jnnah.TurnSnapshot?>()) {
      return (data != null ? _ih4jnnah.TurnSnapshot.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ity1hrw2.UnbookmarkMessageRequest?>()) {
      return (data != null
              ? _ity1hrw2.UnbookmarkMessageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihs4d7mz.UpdateConversationRequest?>()) {
      return (data != null
              ? _ihs4d7mz.UpdateConversationRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8unm495.UpdateConversationSettingsRequest?>()) {
      return (data != null
              ? _i8unm495.UpdateConversationSettingsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifinrrle.McpCatalogConnectionOption?>()) {
      return (data != null
              ? _ifinrrle.McpCatalogConnectionOption.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ih7e7tg6.McpCatalogCredentialField?>()) {
      return (data != null
              ? _ih7e7tg6.McpCatalogCredentialField.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iuef8xcy.McpCatalogEntry?>()) {
      return (data != null ? _iuef8xcy.McpCatalogEntry.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1plf9k0.McpCatalogListing?>()) {
      return (data != null ? _i1plf9k0.McpCatalogListing.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6hg2xtf.CreateMcpServerRequest?>()) {
      return (data != null
              ? _i6hg2xtf.CreateMcpServerRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihyupc89.CreateMcpServerResult?>()) {
      return (data != null
              ? _ihyupc89.CreateMcpServerResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iabui7vl.DeleteMcpServerRequest?>()) {
      return (data != null
              ? _iabui7vl.DeleteMcpServerRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ilmfigs5.DiscoverMcpServerRequest?>()) {
      return (data != null
              ? _ilmfigs5.DiscoverMcpServerRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5i328k3.DiscoverMcpServerResult?>()) {
      return (data != null
              ? _i5i328k3.DiscoverMcpServerResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_igzjg3pi.DiscoveredMcpTool?>()) {
      return (data != null ? _igzjg3pi.DiscoveredMcpTool.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iw1ftww6.McpServerHealth?>()) {
      return (data != null ? _iw1ftww6.McpServerHealth.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ic37m0ag.VerifyMcpServerRequest?>()) {
      return (data != null
              ? _ic37m0ag.VerifyMcpServerRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ig6h5o5u.VerifyMcpServerResult?>()) {
      return (data != null
              ? _ig6h5o5u.VerifyMcpServerResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8ct1fsr.ApiModel?>()) {
      return (data != null ? _i8ct1fsr.ApiModel.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ioo5yu9z.ApiModelProvider?>()) {
      return (data != null ? _ioo5yu9z.ApiModelProvider.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4akrsd1.CreateModelConnectionRequest?>()) {
      return (data != null
              ? _i4akrsd1.CreateModelConnectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_im8o8464.DeleteModelConnectionRequest?>()) {
      return (data != null
              ? _im8o8464.DeleteModelConnectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iuwdkoab.ListModelConnectionsRequest?>()) {
      return (data != null
              ? _iuwdkoab.ListModelConnectionsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1bpxcgb.ListRecentModelSelectionsRequest?>()) {
      return (data != null
              ? _i1bpxcgb.ListRecentModelSelectionsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i926jgxf.ListWorkspaceModelSelectionsRequest?>()) {
      return (data != null
              ? _i926jgxf.ListWorkspaceModelSelectionsRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ikk9qcnz.ModelConnectionView?>()) {
      return (data != null
              ? _ikk9qcnz.ModelConnectionView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_il1l34li.ModelSyncResult?>()) {
      return (data != null ? _il1l34li.ModelSyncResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idnhust5.RecentModelSelection?>()) {
      return (data != null
              ? _idnhust5.RecentModelSelection.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_igm745lu.RecordRecentModelSelectionRequest?>()) {
      return (data != null
              ? _igm745lu.RecordRecentModelSelectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixyi2mo6.TestAndSyncModelConnectionRequest?>()) {
      return (data != null
              ? _ixyi2mo6.TestAndSyncModelConnectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iw5yf4pd.UpdateModelConnectionRequest?>()) {
      return (data != null
              ? _iw5yf4pd.UpdateModelConnectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t ==
        _is.getType<_izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest?>()) {
      return (data != null
              ? _izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest.fromJson(
                  data,
                )
              : null)
          as T;
    }
    if (t == _is.getType<_ic2lxbsg.VerifyModelConnectionRequest?>()) {
      return (data != null
              ? _ic2lxbsg.VerifyModelConnectionRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ibj3h7po.VerifyModelConnectionResult?>()) {
      return (data != null
              ? _ibj3h7po.VerifyModelConnectionResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihf3aqrg.WorkspaceModelConnection?>()) {
      return (data != null
              ? _ihf3aqrg.WorkspaceModelConnection.fromJson(data)
              : null)
          as T;
    }
    if (t ==
        _is.getType<_i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy?>()) {
      return (data != null
              ? _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy.fromJson(
                  data,
                )
              : null)
          as T;
    }
    if (t == _is.getType<_i2zocl9o.WorkspaceModelSelectionView?>()) {
      return (data != null
              ? _i2zocl9o.WorkspaceModelSelectionView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ii7xucwd.BeginUploadRequest?>()) {
      return (data != null ? _ii7xucwd.BeginUploadRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iy4az4cb.BeginUploadResult?>()) {
      return (data != null ? _iy4az4cb.BeginUploadResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ip871ox8.CompleteUploadRequest?>()) {
      return (data != null
              ? _ip871ox8.CompleteUploadRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iae520xs.DeleteObjectRequest?>()) {
      return (data != null
              ? _iae520xs.DeleteObjectRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i99cztt4.GetDownloadRequest?>()) {
      return (data != null ? _i99cztt4.GetDownloadRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ip02joz1.GetDownloadResult?>()) {
      return (data != null ? _ip02joz1.GetDownloadResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ii2nljpm.ObjectDeletion?>()) {
      return (data != null ? _ii2nljpm.ObjectDeletion.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivy9wxc7.ObjectErrorCode?>()) {
      return (data != null ? _ivy9wxc7.ObjectErrorCode.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4o8es85.ObjectException?>()) {
      return (data != null ? _i4o8es85.ObjectException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ino5s3hv.ObjectReference?>()) {
      return (data != null ? _ino5s3hv.ObjectReference.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_is4lmm7s.ObjectResult?>()) {
      return (data != null ? _is4lmm7s.ObjectResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6zmsyes.ObjectUpload?>()) {
      return (data != null ? _i6zmsyes.ObjectUpload.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i52p5grh.WorkspaceObject?>()) {
      return (data != null ? _i52p5grh.WorkspaceObject.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izb0w3ju.CreateSkillResourceRequest?>()) {
      return (data != null
              ? _izb0w3ju.CreateSkillResourceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_if1jjut9.DeleteSkillResourceRequest?>()) {
      return (data != null
              ? _if1jjut9.DeleteSkillResourceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_io015z1p.GetSkillResourceRequest?>()) {
      return (data != null
              ? _io015z1p.GetSkillResourceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iur8dzti.ListSkillResourcesRequest?>()) {
      return (data != null
              ? _iur8dzti.ListSkillResourcesRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_injkqvvw.SkillResource?>()) {
      return (data != null ? _injkqvvw.SkillResource.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ijpixh1a.SkillResourceView?>()) {
      return (data != null ? _ijpixh1a.SkillResourceView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7qp26ki.UpdateSkillResourceRequest?>()) {
      return (data != null
              ? _i7qp26ki.UpdateSkillResourceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i0ekjn7l.WorkspaceStreamEnvelope?>()) {
      return (data != null
              ? _i0ekjn7l.WorkspaceStreamEnvelope.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4zgsr0a.WorkspaceStreamEnvelopeKind?>()) {
      return (data != null
              ? _i4zgsr0a.WorkspaceStreamEnvelopeKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ig40wm3p.WorkspaceSubscribeRequest?>()) {
      return (data != null
              ? _ig40wm3p.WorkspaceSubscribeRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivj0myfi.RecurringWorkerSchedule?>()) {
      return (data != null
              ? _ivj0myfi.RecurringWorkerSchedule.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifhsy8zv.WorkerCoordinatorLease?>()) {
      return (data != null
              ? _ifhsy8zv.WorkerCoordinatorLease.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ic7cyfzr.WorkspaceConversationContext?>()) {
      return (data != null
              ? _ic7cyfzr.WorkspaceConversationContext.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i887etaa.DuplicateWorkspaceAgentRequest?>()) {
      return (data != null
              ? _i887etaa.DuplicateWorkspaceAgentRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1oaqjf3.DuplicateWorkspaceItemRequest?>()) {
      return (data != null
              ? _i1oaqjf3.DuplicateWorkspaceItemRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_io0q4g8e.MutateWorkspaceCredentialRequest?>()) {
      return (data != null
              ? _io0q4g8e.MutateWorkspaceCredentialRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ipy8xct6.MutateWorkspaceCredentialResponse?>()) {
      return (data != null
              ? _ipy8xct6.MutateWorkspaceCredentialResponse.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ipvegfbn.PatchWorkspaceStateRequest?>()) {
      return (data != null
              ? _ipvegfbn.PatchWorkspaceStateRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ig93yftz.PatchWorkspaceStateResponse?>()) {
      return (data != null
              ? _ig93yftz.PatchWorkspaceStateResponse.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ipxnqptw.PutWorkspaceSecretRequest?>()) {
      return (data != null
              ? _ipxnqptw.PutWorkspaceSecretRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iavc361v.PutWorkspaceSecretResponse?>()) {
      return (data != null
              ? _iavc361v.PutWorkspaceSecretResponse.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iz7boq8w.ReadWorkspaceStateRequest?>()) {
      return (data != null
              ? _iz7boq8w.ReadWorkspaceStateRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iqk6zto1.ReadWorkspaceStateResponse?>()) {
      return (data != null
              ? _iqk6zto1.ReadWorkspaceStateResponse.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i0456l9b.WorkspaceContentReport?>()) {
      return (data != null
              ? _i0456l9b.WorkspaceContentReport.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i6ina439.WorkspaceHistoryPolicyRequest?>()) {
      return (data != null
              ? _i6ina439.WorkspaceHistoryPolicyRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iveci0ok.WorkspaceHistoryRestoreRequest?>()) {
      return (data != null
              ? _iveci0ok.WorkspaceHistoryRestoreRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iolo6w4a.WorkspacePatchOperation?>()) {
      return (data != null
              ? _iolo6w4a.WorkspacePatchOperation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihbarnlu.WorkspacePatchOperationKind?>()) {
      return (data != null
              ? _ihbarnlu.WorkspacePatchOperationKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_istj5rvl.WorkspaceRecordSummaryRequest?>()) {
      return (data != null
              ? _istj5rvl.WorkspaceRecordSummaryRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izw41l59.WorkspaceReferenceRecordRequest?>()) {
      return (data != null
              ? _izw41l59.WorkspaceReferenceRecordRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i25xbz7v.WorkspaceReferenceTableRequest?>()) {
      return (data != null
              ? _i25xbz7v.WorkspaceReferenceTableRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ib7agc3j.WorkspaceReferenceTargetRequest?>()) {
      return (data != null
              ? _ib7agc3j.WorkspaceReferenceTargetRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iqzfyfs9.WorkspaceResource?>()) {
      return (data != null ? _iqzfyfs9.WorkspaceResource.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i8d1xr9g.WorkspaceResourceKind?>()) {
      return (data != null
              ? _i8d1xr9g.WorkspaceResourceKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iilez6xa.WorkspaceResourcePage?>()) {
      return (data != null
              ? _iilez6xa.WorkspaceResourcePage.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i0vhsjed.WorkspaceResourcePageRequest?>()) {
      return (data != null
              ? _i0vhsjed.WorkspaceResourcePageRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihvrwgom.WorkspaceRevision?>()) {
      return (data != null ? _ihvrwgom.WorkspaceRevision.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iyjw9v2c.WorkspaceSecret?>()) {
      return (data != null ? _iyjw9v2c.WorkspaceSecret.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iq96p1l9.WorkspaceSecretKind?>()) {
      return (data != null
              ? _iq96p1l9.WorkspaceSecretKind.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ioqbiy3d.WorkspaceSecretScope?>()) {
      return (data != null
              ? _ioqbiy3d.WorkspaceSecretScope.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_il63fuk7.WorkspaceTrashBatch?>()) {
      return (data != null
              ? _il63fuk7.WorkspaceTrashBatch.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i49vb0x7.WorkspaceTrashRequest?>()) {
      return (data != null
              ? _i49vb0x7.WorkspaceTrashRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i00jdb9n.WorkspaceViewMove?>()) {
      return (data != null ? _i00jdb9n.WorkspaceViewMove.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i90blryx.WorkspaceConnectedReadException?>()) {
      return (data != null
              ? _i90blryx.WorkspaceConnectedReadException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i97j1as2.WorkspaceView?>()) {
      return (data != null ? _i97j1as2.WorkspaceView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ihx1e06e.WorkspaceViewListRequest?>()) {
      return (data != null
              ? _ihx1e06e.WorkspaceViewListRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_io73c0ad.WorkspaceViewSaveRequest?>()) {
      return (data != null
              ? _io73c0ad.WorkspaceViewSaveRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ib7b2bmq.AcceptWorkspaceInviteRequest?>()) {
      return (data != null
              ? _ib7b2bmq.AcceptWorkspaceInviteRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iyfjt29r.CloudWorkspace?>()) {
      return (data != null ? _iyfjt29r.CloudWorkspace.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1uzipdf.CloudWorkspaceCapabilities?>()) {
      return (data != null
              ? _i1uzipdf.CloudWorkspaceCapabilities.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixqnubu3.CloudWorkspaceDetail?>()) {
      return (data != null
              ? _ixqnubu3.CloudWorkspaceDetail.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivydga9x.CloudWorkspaceErasureStatus?>()) {
      return (data != null
              ? _ivydga9x.CloudWorkspaceErasureStatus.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ikaytupt.CloudWorkspaceErrorCode?>()) {
      return (data != null
              ? _ikaytupt.CloudWorkspaceErrorCode.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iq0v59d3.CloudWorkspaceException?>()) {
      return (data != null
              ? _iq0v59d3.CloudWorkspaceException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4buxtw8.CloudWorkspaceInviteSummary?>()) {
      return (data != null
              ? _i4buxtw8.CloudWorkspaceInviteSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i3c64tpx.CloudWorkspaceMemberSummary?>()) {
      return (data != null
              ? _i3c64tpx.CloudWorkspaceMemberSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iqlfhfv2.CloudWorkspaceSummary?>()) {
      return (data != null
              ? _iqlfhfv2.CloudWorkspaceSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i2wx1hcz.CreateCloudWorkspaceRequest?>()) {
      return (data != null
              ? _i2wx1hcz.CreateCloudWorkspaceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izpvgmoh.DeclineWorkspaceInviteRequest?>()) {
      return (data != null
              ? _izpvgmoh.DeclineWorkspaceInviteRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_irqsg6pc.DeleteCloudWorkspaceRequest?>()) {
      return (data != null
              ? _irqsg6pc.DeleteCloudWorkspaceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ik86166c.EraseCloudWorkspaceRequest?>()) {
      return (data != null
              ? _ik86166c.EraseCloudWorkspaceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i3slgemv.GetCloudWorkspaceDetailRequest?>()) {
      return (data != null
              ? _i3slgemv.GetCloudWorkspaceDetailRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iojw3n39.InviteWorkspaceMemberRequest?>()) {
      return (data != null
              ? _iojw3n39.InviteWorkspaceMemberRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i90hckxm.LeaveCloudWorkspaceRequest?>()) {
      return (data != null
              ? _i90hckxm.LeaveCloudWorkspaceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ig64imxt.ListCloudWorkspaceInvitesRequest?>()) {
      return (data != null
              ? _ig64imxt.ListCloudWorkspaceInvitesRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iop4tnuf.ListWorkspaceMembersRequest?>()) {
      return (data != null
              ? _iop4tnuf.ListWorkspaceMembersRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_imuwa8ax.PendingWorkspaceInviteSummary?>()) {
      return (data != null
              ? _imuwa8ax.PendingWorkspaceInviteSummary.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ioya5p5j.RemoveWorkspaceMemberRequest?>()) {
      return (data != null
              ? _ioya5p5j.RemoveWorkspaceMemberRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifsfc78n.RenameCloudWorkspaceRequest?>()) {
      return (data != null
              ? _ifsfc78n.RenameCloudWorkspaceRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivko4e0f.RenewWorkspaceInviteRequest?>()) {
      return (data != null
              ? _ivko4e0f.RenewWorkspaceInviteRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iber7w4r.RetryCloudWorkspaceErasureRequest?>()) {
      return (data != null
              ? _iber7w4r.RetryCloudWorkspaceErasureRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iwlbozzh.RevokeWorkspaceInviteRequest?>()) {
      return (data != null
              ? _iwlbozzh.RevokeWorkspaceInviteRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7ana9ux.TransferCloudWorkspaceOwnershipRequest?>()) {
      return (data != null
              ? _i7ana9ux.TransferCloudWorkspaceOwnershipRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i2qmz98c.UpdateWorkspaceMemberRoleRequest?>()) {
      return (data != null
              ? _i2qmz98c.UpdateWorkspaceMemberRoleRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifp2sq2r.WorkspaceAuditRecord?>()) {
      return (data != null
              ? _ifp2sq2r.WorkspaceAuditRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iu5zc1k0.WorkspaceErasureRequest?>()) {
      return (data != null
              ? _iu5zc1k0.WorkspaceErasureRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivvnnphu.WorkspaceEvent?>()) {
      return (data != null ? _ivvnnphu.WorkspaceEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ilpykuxc.WorkspaceInvite?>()) {
      return (data != null ? _ilpykuxc.WorkspaceInvite.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i56tb1yu.WorkspaceMember?>()) {
      return (data != null ? _i56tb1yu.WorkspaceMember.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ia614g7d.WorkspaceMutationReceipt?>()) {
      return (data != null
              ? _ia614g7d.WorkspaceMutationReceipt.fromJson(data)
              : null)
          as T;
    }
    if (t == List<_iczr9u8f.AgentCatalogItem>) {
      return (data as List)
              .map((e) => deserialize<_iczr9u8f.AgentCatalogItem>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_ic5ojtne.ConversationToolCallView>) {
      return (data as List)
              .map((e) => deserialize<_ic5ojtne.ConversationToolCallView>(e))
              .toList()
          as T;
    }
    if (t == List<_i7a0mfc5.ConversationSummary>) {
      return (data as List)
              .map((e) => deserialize<_i7a0mfc5.ConversationSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_iutotoh6.ConversationMessageView>) {
      return (data as List)
              .map((e) => deserialize<_iutotoh6.ConversationMessageView>(e))
              .toList()
          as T;
    }
    if (t == List<_ibysc3rh.ConversationLabelSummary>) {
      return (data as List)
              .map((e) => deserialize<_ibysc3rh.ConversationLabelSummary>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ibysc3rh.ConversationLabelSummary>?>()) {
      return (data != null
              ? (data as List)
                    .map(
                      (e) => deserialize<_ibysc3rh.ConversationLabelSummary>(e),
                    )
                    .toList()
              : null)
          as T;
    }
    if (t == List<int>) {
      return (data as List).map((e) => deserialize<int>(e)).toList() as T;
    }
    if (t == _is.getType<List<int>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<int>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_ir42bm8f.SubmitToolDecisionBatchCall>) {
      return (data as List)
              .map((e) => deserialize<_ir42bm8f.SubmitToolDecisionBatchCall>(e))
              .toList()
          as T;
    }
    if (t == List<_ih7e7tg6.McpCatalogCredentialField>) {
      return (data as List)
              .map((e) => deserialize<_ih7e7tg6.McpCatalogCredentialField>(e))
              .toList()
          as T;
    }
    if (t == List<_ifinrrle.McpCatalogConnectionOption>) {
      return (data as List)
              .map((e) => deserialize<_ifinrrle.McpCatalogConnectionOption>(e))
              .toList()
          as T;
    }
    if (t == List<_igzjg3pi.DiscoveredMcpTool>) {
      return (data as List)
              .map((e) => deserialize<_igzjg3pi.DiscoveredMcpTool>(e))
              .toList()
          as T;
    }
    if (t == Map<String, String>) {
      return (data as Map).map(
        (k, v) => MapEntry(deserialize<String>(k), deserialize<String>(v)),
      ) as T;
    }
    if (t == List<_iolo6w4a.WorkspacePatchOperation>) {
      return (data as List)
              .map((e) => deserialize<_iolo6w4a.WorkspacePatchOperation>(e))
              .toList()
          as T;
    }
    if (t == List<_i00jdb9n.WorkspaceViewMove>) {
      return (data as List)
              .map((e) => deserialize<_i00jdb9n.WorkspaceViewMove>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i00jdb9n.WorkspaceViewMove>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i00jdb9n.WorkspaceViewMove>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_iqzfyfs9.WorkspaceResource>) {
      return (data as List)
              .map((e) => deserialize<_iqzfyfs9.WorkspaceResource>(e))
              .toList()
          as T;
    }
    if (t == List<_i0vhsjed.WorkspaceResourcePageRequest>) {
      return (data as List)
              .map(
                (e) => deserialize<_i0vhsjed.WorkspaceResourcePageRequest>(e),
              )
              .toList()
          as T;
    }
    if (t == List<_iilez6xa.WorkspaceResourcePage>) {
      return (data as List)
              .map((e) => deserialize<_iilez6xa.WorkspaceResourcePage>(e))
              .toList()
          as T;
    }
    if (t == List<_ivvnnphu.WorkspaceEvent>) {
      return (data as List)
              .map((e) => deserialize<_ivvnnphu.WorkspaceEvent>(e))
              .toList()
          as T;
    }
    if (t == List<_ixyz6pla.WorkspaceResource>) {
      return (data as List)
              .map((e) => deserialize<_ixyz6pla.WorkspaceResource>(e))
              .toList()
          as T;
    }
    if (t == List<_itibmfuz.ConversationSummary>) {
      return (data as List)
              .map((e) => deserialize<_itibmfuz.ConversationSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_il2ljt3z.ConversationLabelSummary>) {
      return (data as List)
              .map((e) => deserialize<_il2ljt3z.ConversationLabelSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_icvgm34f.ConversationMessageView>) {
      return (data as List)
              .map((e) => deserialize<_icvgm34f.ConversationMessageView>(e))
              .toList()
          as T;
    }
    if (t == List<_iiqbx0k7.MessageBookmarkView>) {
      return (data as List)
              .map((e) => deserialize<_iiqbx0k7.MessageBookmarkView>(e))
              .toList()
          as T;
    }
    if (t == List<_inj3grkb.ConversationMessageSearchResult>) {
      return (data as List)
              .map(
                (e) =>
                    deserialize<_inj3grkb.ConversationMessageSearchResult>(e),
              )
              .toList()
          as T;
    }
    if (t == List<_idn3a4nr.BackgroundWorkView>) {
      return (data as List)
              .map((e) => deserialize<_idn3a4nr.BackgroundWorkView>(e))
              .toList()
          as T;
    }
    if (t == List<_ii9o7wlj.McpCatalogListing>) {
      return (data as List)
              .map((e) => deserialize<_ii9o7wlj.McpCatalogListing>(e))
              .toList()
          as T;
    }
    if (t == List<_ifmbbpx3.ApiModelProvider>) {
      return (data as List)
              .map((e) => deserialize<_ifmbbpx3.ApiModelProvider>(e))
              .toList()
          as T;
    }
    if (t == List<_il9jpql1.ApiModel>) {
      return (data as List)
              .map((e) => deserialize<_il9jpql1.ApiModel>(e))
              .toList()
          as T;
    }
    if (t == List<_imf0a6vt.ModelConnectionView>) {
      return (data as List)
              .map((e) => deserialize<_imf0a6vt.ModelConnectionView>(e))
              .toList()
          as T;
    }
    if (t == List<_ipmnqqs6.WorkspaceModelSelectionView>) {
      return (data as List)
              .map((e) => deserialize<_ipmnqqs6.WorkspaceModelSelectionView>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_i8gs5y5r.SkillResourceView>) {
      return (data as List)
              .map((e) => deserialize<_i8gs5y5r.SkillResourceView>(e))
              .toList()
          as T;
    }
    if (t == List<_i7rt6swg.WorkspaceView>) {
      return (data as List)
              .map((e) => deserialize<_i7rt6swg.WorkspaceView>(e))
              .toList()
          as T;
    }
    if (t == List<_iyxk4tde.CloudWorkspaceSummary>) {
      return (data as List)
              .map((e) => deserialize<_iyxk4tde.CloudWorkspaceSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_i0azczsv.PendingWorkspaceInviteSummary>) {
      return (data as List)
              .map(
                (e) => deserialize<_i0azczsv.PendingWorkspaceInviteSummary>(e),
              )
              .toList()
          as T;
    }
    if (t == List<_i7tlx5z8.CloudWorkspaceMemberSummary>) {
      return (data as List)
              .map((e) => deserialize<_i7tlx5z8.CloudWorkspaceMemberSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_i78h3alq.CloudWorkspaceInviteSummary>) {
      return (data as List)
              .map((e) => deserialize<_i78h3alq.CloudWorkspaceInviteSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_ii5ucqby.CloudWorkspaceErasureStatus>) {
      return (data as List)
              .map((e) => deserialize<_ii5ucqby.CloudWorkspaceErasureStatus>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _i0kh9vnq.AccountSummary => 'AccountSummary',
      _iczr9u8f.AgentCatalogItem => 'AgentCatalogItem',
      _ib4whsrz.AgentCatalogPage => 'AgentCatalogPage',
      _i0h0m7az.AgentCatalogStatus => 'AgentCatalogStatus',
      _icsw3jh1.AgentCatalogType => 'AgentCatalogType',
      _izubbx9m.AgentCatalogVisibility => 'AgentCatalogVisibility',
      _i84solqu.GetAgentResourcesRequest => 'GetAgentResourcesRequest',
      _ilueer9m.ListAgentsRequest => 'ListAgentsRequest',
      _i76zqh14.BackgroundWorkRecord => 'BackgroundWorkRecord',
      _ikckz8j1.BackgroundWorkView => 'BackgroundWorkView',
      _ihrj16d1.BookmarkMessageRequest => 'BookmarkMessageRequest',
      _iarqshx6.CancelTurnRequest => 'CancelTurnRequest',
      _ico4fmpw.CloudProviderConsentState => 'CloudProviderConsentState',
      _icatmm0a.CloudProviderDisclosure => 'CloudProviderDisclosure',
      _iusxzhw9.CloudProviderGrant => 'CloudProviderGrant',
      _isyd7s84.CompactConversationRequest => 'CompactConversationRequest',
      _ik5xiz1a.ConnectorWrite => 'ConnectorWrite',
      _ialxa16r.ContinueConversationRequest => 'ContinueConversationRequest',
      _iwrs6sde.ContinueTurnRequest => 'ContinueTurnRequest',
      _iivijtsr.Conversation => 'Conversation',
      _iz6esn7o.ConversationErrorCode => 'ConversationErrorCode',
      _i77s958n.ConversationEvent => 'ConversationEvent',
      _i5gn99j4.ConversationEventType => 'ConversationEventType',
      _i4box1gt.ConversationException => 'ConversationException',
      _iznwbo5b.ConversationExecution => 'ConversationExecution',
      _ij9w9f8d.ConversationExecutionView => 'ConversationExecutionView',
      _iq1eovrr.ConversationJob => 'ConversationJob',
      _ifp5ysfq.ConversationLabel => 'ConversationLabel',
      _ixuinp9e.ConversationLabelAssignment => 'ConversationLabelAssignment',
      _ibysc3rh.ConversationLabelSummary => 'ConversationLabelSummary',
      _ibea51bx.ConversationMessage => 'ConversationMessage',
      _iz9vdf0f.ConversationMessageSearchResult =>
        'ConversationMessageSearchResult',
      _iutotoh6.ConversationMessageView => 'ConversationMessageView',
      _iz02ruas.ConversationMutationResult => 'ConversationMutationResult',
      _icl1rfiv.ConversationPage => 'ConversationPage',
      _icx9bns3.ConversationProjectionView => 'ConversationProjectionView',
      _i4omaws8.ConversationSnapshot => 'ConversationSnapshot',
      _irrmkjcu.ConversationStreamEvent => 'ConversationStreamEvent',
      _i6hxcode.ConversationSubscribeRequest => 'ConversationSubscribeRequest',
      _i7a0mfc5.ConversationSummary => 'ConversationSummary',
      _iflac717.ConversationToolCall => 'ConversationToolCall',
      _ic5ojtne.ConversationToolCallView => 'ConversationToolCallView',
      _i7mmki1w.ConversationTurn => 'ConversationTurn',
      _ir5w321b.ConversationTurnView => 'ConversationTurnView',
      _iii6xlqw.ConversationUsage => 'ConversationUsage',
      _ib1rcjiw.CreateConversationLabelRequest =>
        'CreateConversationLabelRequest',
      _i4shnjby.CreateConversationRequest => 'CreateConversationRequest',
      _i71gm7a6.DeleteConversationLabelRequest =>
        'DeleteConversationLabelRequest',
      _iqsppx3t.DeleteConversationRequest => 'DeleteConversationRequest',
      _iibrmzly.DetachToolCallRequest => 'DetachToolCallRequest',
      _iybdpw96.EditPendingConversationMessageRequest =>
        'EditPendingConversationMessageRequest',
      _i4amghcc.ForkConversationRequest => 'ForkConversationRequest',
      _ixb0z1tn.GetConversationRequest => 'GetConversationRequest',
      _ilyvwvdb.GetTurnRequest => 'GetTurnRequest',
      _i8d22946.ListBackgroundWorksRequest => 'ListBackgroundWorksRequest',
      _i7gf0at6.ListConversationLabelsRequest =>
        'ListConversationLabelsRequest',
      _it91nt4l.ListConversationMessagesRequest =>
        'ListConversationMessagesRequest',
      _itcpel99.ListConversationsRequest => 'ListConversationsRequest',
      _ii5kz2rj.ListMessageBookmarksRequest => 'ListMessageBookmarksRequest',
      _i7h0nodu.MessageBookmark => 'MessageBookmark',
      _i3vkah52.MessageBookmarkView => 'MessageBookmarkView',
      _i32k4voa.ProviderAdmission => 'ProviderAdmission',
      _ih2np1vh.ProviderAdmissionLock => 'ProviderAdmissionLock',
      _i7moywui.ProviderAdmissionReservation => 'ProviderAdmissionReservation',
      _ido51m94.QueueConversationMessageRequest =>
        'QueueConversationMessageRequest',
      _iy526sio.RemovePendingConversationMessageRequest =>
        'RemovePendingConversationMessageRequest',
      _iyxy6qz5.RenameConversationLabelRequest =>
        'RenameConversationLabelRequest',
      _infbxzxr.ReorderPendingConversationMessageRequest =>
        'ReorderPendingConversationMessageRequest',
      _ia1pnkb0.RestoreConversationCheckpointRequest =>
        'RestoreConversationCheckpointRequest',
      _iajm9iqs.SearchConversationMessagesRequest =>
        'SearchConversationMessagesRequest',
      _ibcr547f.SetConversationLabelsRequest => 'SetConversationLabelsRequest',
      _iocu6u94.StartTurnRequest => 'StartTurnRequest',
      _iw8le0j7.StartTurnResult => 'StartTurnResult',
      _i4yes7gs.StopBackgroundWorkRequest => 'StopBackgroundWorkRequest',
      _i4cgq7zt.StopConversationRequest => 'StopConversationRequest',
      _ir42bm8f.SubmitToolDecisionBatchCall => 'SubmitToolDecisionBatchCall',
      _itvwh93k.SubmitToolDecisionBatchRequest =>
        'SubmitToolDecisionBatchRequest',
      _iab6jpet.SubmitToolDecisionBatchResult =>
        'SubmitToolDecisionBatchResult',
      _inla43mu.SubmitToolDecisionRequest => 'SubmitToolDecisionRequest',
      _ih4jnnah.TurnSnapshot => 'TurnSnapshot',
      _ity1hrw2.UnbookmarkMessageRequest => 'UnbookmarkMessageRequest',
      _ihs4d7mz.UpdateConversationRequest => 'UpdateConversationRequest',
      _i8unm495.UpdateConversationSettingsRequest =>
        'UpdateConversationSettingsRequest',
      _ifinrrle.McpCatalogConnectionOption => 'McpCatalogConnectionOption',
      _ih7e7tg6.McpCatalogCredentialField => 'McpCatalogCredentialField',
      _iuef8xcy.McpCatalogEntry => 'McpCatalogEntry',
      _i1plf9k0.McpCatalogListing => 'McpCatalogListing',
      _i6hg2xtf.CreateMcpServerRequest => 'CreateMcpServerRequest',
      _ihyupc89.CreateMcpServerResult => 'CreateMcpServerResult',
      _iabui7vl.DeleteMcpServerRequest => 'DeleteMcpServerRequest',
      _ilmfigs5.DiscoverMcpServerRequest => 'DiscoverMcpServerRequest',
      _i5i328k3.DiscoverMcpServerResult => 'DiscoverMcpServerResult',
      _igzjg3pi.DiscoveredMcpTool => 'DiscoveredMcpTool',
      _iw1ftww6.McpServerHealth => 'McpServerHealth',
      _ic37m0ag.VerifyMcpServerRequest => 'VerifyMcpServerRequest',
      _ig6h5o5u.VerifyMcpServerResult => 'VerifyMcpServerResult',
      _i8ct1fsr.ApiModel => 'ApiModel',
      _ioo5yu9z.ApiModelProvider => 'ApiModelProvider',
      _i4akrsd1.CreateModelConnectionRequest => 'CreateModelConnectionRequest',
      _im8o8464.DeleteModelConnectionRequest => 'DeleteModelConnectionRequest',
      _iuwdkoab.ListModelConnectionsRequest => 'ListModelConnectionsRequest',
      _i1bpxcgb.ListRecentModelSelectionsRequest =>
        'ListRecentModelSelectionsRequest',
      _i926jgxf.ListWorkspaceModelSelectionsRequest =>
        'ListWorkspaceModelSelectionsRequest',
      _ikk9qcnz.ModelConnectionView => 'ModelConnectionView',
      _il1l34li.ModelSyncResult => 'ModelSyncResult',
      _idnhust5.RecentModelSelection => 'RecentModelSelection',
      _igm745lu.RecordRecentModelSelectionRequest =>
        'RecordRecentModelSelectionRequest',
      _ixyi2mo6.TestAndSyncModelConnectionRequest =>
        'TestAndSyncModelConnectionRequest',
      _iw5yf4pd.UpdateModelConnectionRequest => 'UpdateModelConnectionRequest',
      _izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest =>
        'UpdateWorkspaceModelSelectionPolicyRequest',
      _ic2lxbsg.VerifyModelConnectionRequest => 'VerifyModelConnectionRequest',
      _ibj3h7po.VerifyModelConnectionResult => 'VerifyModelConnectionResult',
      _ihf3aqrg.WorkspaceModelConnection => 'WorkspaceModelConnection',
      _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy =>
        'WorkspaceModelSelectionToolSamplingPolicy',
      _i2zocl9o.WorkspaceModelSelectionView => 'WorkspaceModelSelectionView',
      _ii7xucwd.BeginUploadRequest => 'BeginUploadRequest',
      _iy4az4cb.BeginUploadResult => 'BeginUploadResult',
      _ip871ox8.CompleteUploadRequest => 'CompleteUploadRequest',
      _iae520xs.DeleteObjectRequest => 'DeleteObjectRequest',
      _i99cztt4.GetDownloadRequest => 'GetDownloadRequest',
      _ip02joz1.GetDownloadResult => 'GetDownloadResult',
      _ii2nljpm.ObjectDeletion => 'ObjectDeletion',
      _ivy9wxc7.ObjectErrorCode => 'ObjectErrorCode',
      _i4o8es85.ObjectException => 'ObjectException',
      _ino5s3hv.ObjectReference => 'ObjectReference',
      _is4lmm7s.ObjectResult => 'ObjectResult',
      _i6zmsyes.ObjectUpload => 'ObjectUpload',
      _i52p5grh.WorkspaceObject => 'WorkspaceObject',
      _izb0w3ju.CreateSkillResourceRequest => 'CreateSkillResourceRequest',
      _if1jjut9.DeleteSkillResourceRequest => 'DeleteSkillResourceRequest',
      _io015z1p.GetSkillResourceRequest => 'GetSkillResourceRequest',
      _iur8dzti.ListSkillResourcesRequest => 'ListSkillResourcesRequest',
      _injkqvvw.SkillResource => 'SkillResource',
      _ijpixh1a.SkillResourceView => 'SkillResourceView',
      _i7qp26ki.UpdateSkillResourceRequest => 'UpdateSkillResourceRequest',
      _i0ekjn7l.WorkspaceStreamEnvelope => 'WorkspaceStreamEnvelope',
      _i4zgsr0a.WorkspaceStreamEnvelopeKind => 'WorkspaceStreamEnvelopeKind',
      _ig40wm3p.WorkspaceSubscribeRequest => 'WorkspaceSubscribeRequest',
      _ivj0myfi.RecurringWorkerSchedule => 'RecurringWorkerSchedule',
      _ifhsy8zv.WorkerCoordinatorLease => 'WorkerCoordinatorLease',
      _ic7cyfzr.WorkspaceConversationContext => 'WorkspaceConversationContext',
      _i887etaa.DuplicateWorkspaceAgentRequest =>
        'DuplicateWorkspaceAgentRequest',
      _i1oaqjf3.DuplicateWorkspaceItemRequest =>
        'DuplicateWorkspaceItemRequest',
      _io0q4g8e.MutateWorkspaceCredentialRequest =>
        'MutateWorkspaceCredentialRequest',
      _ipy8xct6.MutateWorkspaceCredentialResponse =>
        'MutateWorkspaceCredentialResponse',
      _ipvegfbn.PatchWorkspaceStateRequest => 'PatchWorkspaceStateRequest',
      _ig93yftz.PatchWorkspaceStateResponse => 'PatchWorkspaceStateResponse',
      _ipxnqptw.PutWorkspaceSecretRequest => 'PutWorkspaceSecretRequest',
      _iavc361v.PutWorkspaceSecretResponse => 'PutWorkspaceSecretResponse',
      _iz7boq8w.ReadWorkspaceStateRequest => 'ReadWorkspaceStateRequest',
      _iqk6zto1.ReadWorkspaceStateResponse => 'ReadWorkspaceStateResponse',
      _i0456l9b.WorkspaceContentReport => 'WorkspaceContentReport',
      _i6ina439.WorkspaceHistoryPolicyRequest =>
        'WorkspaceHistoryPolicyRequest',
      _iveci0ok.WorkspaceHistoryRestoreRequest =>
        'WorkspaceHistoryRestoreRequest',
      _iolo6w4a.WorkspacePatchOperation => 'WorkspacePatchOperation',
      _ihbarnlu.WorkspacePatchOperationKind => 'WorkspacePatchOperationKind',
      _istj5rvl.WorkspaceRecordSummaryRequest =>
        'WorkspaceRecordSummaryRequest',
      _izw41l59.WorkspaceReferenceRecordRequest =>
        'WorkspaceReferenceRecordRequest',
      _i25xbz7v.WorkspaceReferenceTableRequest =>
        'WorkspaceReferenceTableRequest',
      _ib7agc3j.WorkspaceReferenceTargetRequest =>
        'WorkspaceReferenceTargetRequest',
      _iqzfyfs9.WorkspaceResource => 'WorkspaceResource',
      _i8d1xr9g.WorkspaceResourceKind => 'WorkspaceResourceKind',
      _iilez6xa.WorkspaceResourcePage => 'WorkspaceResourcePage',
      _i0vhsjed.WorkspaceResourcePageRequest => 'WorkspaceResourcePageRequest',
      _ihvrwgom.WorkspaceRevision => 'WorkspaceRevision',
      _iyjw9v2c.WorkspaceSecret => 'WorkspaceSecret',
      _iq96p1l9.WorkspaceSecretKind => 'WorkspaceSecretKind',
      _ioqbiy3d.WorkspaceSecretScope => 'WorkspaceSecretScope',
      _il63fuk7.WorkspaceTrashBatch => 'WorkspaceTrashBatch',
      _i49vb0x7.WorkspaceTrashRequest => 'WorkspaceTrashRequest',
      _i00jdb9n.WorkspaceViewMove => 'WorkspaceViewMove',
      _i90blryx.WorkspaceConnectedReadException =>
        'WorkspaceConnectedReadException',
      _i97j1as2.WorkspaceView => 'WorkspaceView',
      _ihx1e06e.WorkspaceViewListRequest => 'WorkspaceViewListRequest',
      _io73c0ad.WorkspaceViewSaveRequest => 'WorkspaceViewSaveRequest',
      _ib7b2bmq.AcceptWorkspaceInviteRequest => 'AcceptWorkspaceInviteRequest',
      _iyfjt29r.CloudWorkspace => 'CloudWorkspace',
      _i1uzipdf.CloudWorkspaceCapabilities => 'CloudWorkspaceCapabilities',
      _ixqnubu3.CloudWorkspaceDetail => 'CloudWorkspaceDetail',
      _ivydga9x.CloudWorkspaceErasureStatus => 'CloudWorkspaceErasureStatus',
      _ikaytupt.CloudWorkspaceErrorCode => 'CloudWorkspaceErrorCode',
      _iq0v59d3.CloudWorkspaceException => 'CloudWorkspaceException',
      _i4buxtw8.CloudWorkspaceInviteSummary => 'CloudWorkspaceInviteSummary',
      _i3c64tpx.CloudWorkspaceMemberSummary => 'CloudWorkspaceMemberSummary',
      _iqlfhfv2.CloudWorkspaceSummary => 'CloudWorkspaceSummary',
      _i2wx1hcz.CreateCloudWorkspaceRequest => 'CreateCloudWorkspaceRequest',
      _izpvgmoh.DeclineWorkspaceInviteRequest =>
        'DeclineWorkspaceInviteRequest',
      _irqsg6pc.DeleteCloudWorkspaceRequest => 'DeleteCloudWorkspaceRequest',
      _ik86166c.EraseCloudWorkspaceRequest => 'EraseCloudWorkspaceRequest',
      _i3slgemv.GetCloudWorkspaceDetailRequest =>
        'GetCloudWorkspaceDetailRequest',
      _iojw3n39.InviteWorkspaceMemberRequest => 'InviteWorkspaceMemberRequest',
      _i90hckxm.LeaveCloudWorkspaceRequest => 'LeaveCloudWorkspaceRequest',
      _ig64imxt.ListCloudWorkspaceInvitesRequest =>
        'ListCloudWorkspaceInvitesRequest',
      _iop4tnuf.ListWorkspaceMembersRequest => 'ListWorkspaceMembersRequest',
      _imuwa8ax.PendingWorkspaceInviteSummary =>
        'PendingWorkspaceInviteSummary',
      _ioya5p5j.RemoveWorkspaceMemberRequest => 'RemoveWorkspaceMemberRequest',
      _ifsfc78n.RenameCloudWorkspaceRequest => 'RenameCloudWorkspaceRequest',
      _ivko4e0f.RenewWorkspaceInviteRequest => 'RenewWorkspaceInviteRequest',
      _iber7w4r.RetryCloudWorkspaceErasureRequest =>
        'RetryCloudWorkspaceErasureRequest',
      _iwlbozzh.RevokeWorkspaceInviteRequest => 'RevokeWorkspaceInviteRequest',
      _i7ana9ux.TransferCloudWorkspaceOwnershipRequest =>
        'TransferCloudWorkspaceOwnershipRequest',
      _i2qmz98c.UpdateWorkspaceMemberRoleRequest =>
        'UpdateWorkspaceMemberRoleRequest',
      _ifp2sq2r.WorkspaceAuditRecord => 'WorkspaceAuditRecord',
      _iu5zc1k0.WorkspaceErasureRequest => 'WorkspaceErasureRequest',
      _ivvnnphu.WorkspaceEvent => 'WorkspaceEvent',
      _ilpykuxc.WorkspaceInvite => 'WorkspaceInvite',
      _i56tb1yu.WorkspaceMember => 'WorkspaceMember',
      _ia614g7d.WorkspaceMutationReceipt => 'WorkspaceMutationReceipt',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('auravibes.', '');
    }

    switch (data) {
      case _i0kh9vnq.AccountSummary():
        return 'AccountSummary';
      case _iczr9u8f.AgentCatalogItem():
        return 'AgentCatalogItem';
      case _ib4whsrz.AgentCatalogPage():
        return 'AgentCatalogPage';
      case _i0h0m7az.AgentCatalogStatus():
        return 'AgentCatalogStatus';
      case _icsw3jh1.AgentCatalogType():
        return 'AgentCatalogType';
      case _izubbx9m.AgentCatalogVisibility():
        return 'AgentCatalogVisibility';
      case _i84solqu.GetAgentResourcesRequest():
        return 'GetAgentResourcesRequest';
      case _ilueer9m.ListAgentsRequest():
        return 'ListAgentsRequest';
      case _i76zqh14.BackgroundWorkRecord():
        return 'BackgroundWorkRecord';
      case _ikckz8j1.BackgroundWorkView():
        return 'BackgroundWorkView';
      case _ihrj16d1.BookmarkMessageRequest():
        return 'BookmarkMessageRequest';
      case _iarqshx6.CancelTurnRequest():
        return 'CancelTurnRequest';
      case _ico4fmpw.CloudProviderConsentState():
        return 'CloudProviderConsentState';
      case _icatmm0a.CloudProviderDisclosure():
        return 'CloudProviderDisclosure';
      case _iusxzhw9.CloudProviderGrant():
        return 'CloudProviderGrant';
      case _isyd7s84.CompactConversationRequest():
        return 'CompactConversationRequest';
      case _ik5xiz1a.ConnectorWrite():
        return 'ConnectorWrite';
      case _ialxa16r.ContinueConversationRequest():
        return 'ContinueConversationRequest';
      case _iwrs6sde.ContinueTurnRequest():
        return 'ContinueTurnRequest';
      case _iivijtsr.Conversation():
        return 'Conversation';
      case _iz6esn7o.ConversationErrorCode():
        return 'ConversationErrorCode';
      case _i77s958n.ConversationEvent():
        return 'ConversationEvent';
      case _i5gn99j4.ConversationEventType():
        return 'ConversationEventType';
      case _i4box1gt.ConversationException():
        return 'ConversationException';
      case _iznwbo5b.ConversationExecution():
        return 'ConversationExecution';
      case _ij9w9f8d.ConversationExecutionView():
        return 'ConversationExecutionView';
      case _iq1eovrr.ConversationJob():
        return 'ConversationJob';
      case _ifp5ysfq.ConversationLabel():
        return 'ConversationLabel';
      case _ixuinp9e.ConversationLabelAssignment():
        return 'ConversationLabelAssignment';
      case _ibysc3rh.ConversationLabelSummary():
        return 'ConversationLabelSummary';
      case _ibea51bx.ConversationMessage():
        return 'ConversationMessage';
      case _iz9vdf0f.ConversationMessageSearchResult():
        return 'ConversationMessageSearchResult';
      case _iutotoh6.ConversationMessageView():
        return 'ConversationMessageView';
      case _iz02ruas.ConversationMutationResult():
        return 'ConversationMutationResult';
      case _icl1rfiv.ConversationPage():
        return 'ConversationPage';
      case _icx9bns3.ConversationProjectionView():
        return 'ConversationProjectionView';
      case _i4omaws8.ConversationSnapshot():
        return 'ConversationSnapshot';
      case _irrmkjcu.ConversationStreamEvent():
        return 'ConversationStreamEvent';
      case _i6hxcode.ConversationSubscribeRequest():
        return 'ConversationSubscribeRequest';
      case _i7a0mfc5.ConversationSummary():
        return 'ConversationSummary';
      case _iflac717.ConversationToolCall():
        return 'ConversationToolCall';
      case _ic5ojtne.ConversationToolCallView():
        return 'ConversationToolCallView';
      case _i7mmki1w.ConversationTurn():
        return 'ConversationTurn';
      case _ir5w321b.ConversationTurnView():
        return 'ConversationTurnView';
      case _iii6xlqw.ConversationUsage():
        return 'ConversationUsage';
      case _ib1rcjiw.CreateConversationLabelRequest():
        return 'CreateConversationLabelRequest';
      case _i4shnjby.CreateConversationRequest():
        return 'CreateConversationRequest';
      case _i71gm7a6.DeleteConversationLabelRequest():
        return 'DeleteConversationLabelRequest';
      case _iqsppx3t.DeleteConversationRequest():
        return 'DeleteConversationRequest';
      case _iibrmzly.DetachToolCallRequest():
        return 'DetachToolCallRequest';
      case _iybdpw96.EditPendingConversationMessageRequest():
        return 'EditPendingConversationMessageRequest';
      case _i4amghcc.ForkConversationRequest():
        return 'ForkConversationRequest';
      case _ixb0z1tn.GetConversationRequest():
        return 'GetConversationRequest';
      case _ilyvwvdb.GetTurnRequest():
        return 'GetTurnRequest';
      case _i8d22946.ListBackgroundWorksRequest():
        return 'ListBackgroundWorksRequest';
      case _i7gf0at6.ListConversationLabelsRequest():
        return 'ListConversationLabelsRequest';
      case _it91nt4l.ListConversationMessagesRequest():
        return 'ListConversationMessagesRequest';
      case _itcpel99.ListConversationsRequest():
        return 'ListConversationsRequest';
      case _ii5kz2rj.ListMessageBookmarksRequest():
        return 'ListMessageBookmarksRequest';
      case _i7h0nodu.MessageBookmark():
        return 'MessageBookmark';
      case _i3vkah52.MessageBookmarkView():
        return 'MessageBookmarkView';
      case _i32k4voa.ProviderAdmission():
        return 'ProviderAdmission';
      case _ih2np1vh.ProviderAdmissionLock():
        return 'ProviderAdmissionLock';
      case _i7moywui.ProviderAdmissionReservation():
        return 'ProviderAdmissionReservation';
      case _ido51m94.QueueConversationMessageRequest():
        return 'QueueConversationMessageRequest';
      case _iy526sio.RemovePendingConversationMessageRequest():
        return 'RemovePendingConversationMessageRequest';
      case _iyxy6qz5.RenameConversationLabelRequest():
        return 'RenameConversationLabelRequest';
      case _infbxzxr.ReorderPendingConversationMessageRequest():
        return 'ReorderPendingConversationMessageRequest';
      case _ia1pnkb0.RestoreConversationCheckpointRequest():
        return 'RestoreConversationCheckpointRequest';
      case _iajm9iqs.SearchConversationMessagesRequest():
        return 'SearchConversationMessagesRequest';
      case _ibcr547f.SetConversationLabelsRequest():
        return 'SetConversationLabelsRequest';
      case _iocu6u94.StartTurnRequest():
        return 'StartTurnRequest';
      case _iw8le0j7.StartTurnResult():
        return 'StartTurnResult';
      case _i4yes7gs.StopBackgroundWorkRequest():
        return 'StopBackgroundWorkRequest';
      case _i4cgq7zt.StopConversationRequest():
        return 'StopConversationRequest';
      case _ir42bm8f.SubmitToolDecisionBatchCall():
        return 'SubmitToolDecisionBatchCall';
      case _itvwh93k.SubmitToolDecisionBatchRequest():
        return 'SubmitToolDecisionBatchRequest';
      case _iab6jpet.SubmitToolDecisionBatchResult():
        return 'SubmitToolDecisionBatchResult';
      case _inla43mu.SubmitToolDecisionRequest():
        return 'SubmitToolDecisionRequest';
      case _ih4jnnah.TurnSnapshot():
        return 'TurnSnapshot';
      case _ity1hrw2.UnbookmarkMessageRequest():
        return 'UnbookmarkMessageRequest';
      case _ihs4d7mz.UpdateConversationRequest():
        return 'UpdateConversationRequest';
      case _i8unm495.UpdateConversationSettingsRequest():
        return 'UpdateConversationSettingsRequest';
      case _ifinrrle.McpCatalogConnectionOption():
        return 'McpCatalogConnectionOption';
      case _ih7e7tg6.McpCatalogCredentialField():
        return 'McpCatalogCredentialField';
      case _iuef8xcy.McpCatalogEntry():
        return 'McpCatalogEntry';
      case _i1plf9k0.McpCatalogListing():
        return 'McpCatalogListing';
      case _i6hg2xtf.CreateMcpServerRequest():
        return 'CreateMcpServerRequest';
      case _ihyupc89.CreateMcpServerResult():
        return 'CreateMcpServerResult';
      case _iabui7vl.DeleteMcpServerRequest():
        return 'DeleteMcpServerRequest';
      case _ilmfigs5.DiscoverMcpServerRequest():
        return 'DiscoverMcpServerRequest';
      case _i5i328k3.DiscoverMcpServerResult():
        return 'DiscoverMcpServerResult';
      case _igzjg3pi.DiscoveredMcpTool():
        return 'DiscoveredMcpTool';
      case _iw1ftww6.McpServerHealth():
        return 'McpServerHealth';
      case _ic37m0ag.VerifyMcpServerRequest():
        return 'VerifyMcpServerRequest';
      case _ig6h5o5u.VerifyMcpServerResult():
        return 'VerifyMcpServerResult';
      case _i8ct1fsr.ApiModel():
        return 'ApiModel';
      case _ioo5yu9z.ApiModelProvider():
        return 'ApiModelProvider';
      case _i4akrsd1.CreateModelConnectionRequest():
        return 'CreateModelConnectionRequest';
      case _im8o8464.DeleteModelConnectionRequest():
        return 'DeleteModelConnectionRequest';
      case _iuwdkoab.ListModelConnectionsRequest():
        return 'ListModelConnectionsRequest';
      case _i1bpxcgb.ListRecentModelSelectionsRequest():
        return 'ListRecentModelSelectionsRequest';
      case _i926jgxf.ListWorkspaceModelSelectionsRequest():
        return 'ListWorkspaceModelSelectionsRequest';
      case _ikk9qcnz.ModelConnectionView():
        return 'ModelConnectionView';
      case _il1l34li.ModelSyncResult():
        return 'ModelSyncResult';
      case _idnhust5.RecentModelSelection():
        return 'RecentModelSelection';
      case _igm745lu.RecordRecentModelSelectionRequest():
        return 'RecordRecentModelSelectionRequest';
      case _ixyi2mo6.TestAndSyncModelConnectionRequest():
        return 'TestAndSyncModelConnectionRequest';
      case _iw5yf4pd.UpdateModelConnectionRequest():
        return 'UpdateModelConnectionRequest';
      case _izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest():
        return 'UpdateWorkspaceModelSelectionPolicyRequest';
      case _ic2lxbsg.VerifyModelConnectionRequest():
        return 'VerifyModelConnectionRequest';
      case _ibj3h7po.VerifyModelConnectionResult():
        return 'VerifyModelConnectionResult';
      case _ihf3aqrg.WorkspaceModelConnection():
        return 'WorkspaceModelConnection';
      case _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy():
        return 'WorkspaceModelSelectionToolSamplingPolicy';
      case _i2zocl9o.WorkspaceModelSelectionView():
        return 'WorkspaceModelSelectionView';
      case _ii7xucwd.BeginUploadRequest():
        return 'BeginUploadRequest';
      case _iy4az4cb.BeginUploadResult():
        return 'BeginUploadResult';
      case _ip871ox8.CompleteUploadRequest():
        return 'CompleteUploadRequest';
      case _iae520xs.DeleteObjectRequest():
        return 'DeleteObjectRequest';
      case _i99cztt4.GetDownloadRequest():
        return 'GetDownloadRequest';
      case _ip02joz1.GetDownloadResult():
        return 'GetDownloadResult';
      case _ii2nljpm.ObjectDeletion():
        return 'ObjectDeletion';
      case _ivy9wxc7.ObjectErrorCode():
        return 'ObjectErrorCode';
      case _i4o8es85.ObjectException():
        return 'ObjectException';
      case _ino5s3hv.ObjectReference():
        return 'ObjectReference';
      case _is4lmm7s.ObjectResult():
        return 'ObjectResult';
      case _i6zmsyes.ObjectUpload():
        return 'ObjectUpload';
      case _i52p5grh.WorkspaceObject():
        return 'WorkspaceObject';
      case _izb0w3ju.CreateSkillResourceRequest():
        return 'CreateSkillResourceRequest';
      case _if1jjut9.DeleteSkillResourceRequest():
        return 'DeleteSkillResourceRequest';
      case _io015z1p.GetSkillResourceRequest():
        return 'GetSkillResourceRequest';
      case _iur8dzti.ListSkillResourcesRequest():
        return 'ListSkillResourcesRequest';
      case _injkqvvw.SkillResource():
        return 'SkillResource';
      case _ijpixh1a.SkillResourceView():
        return 'SkillResourceView';
      case _i7qp26ki.UpdateSkillResourceRequest():
        return 'UpdateSkillResourceRequest';
      case _i0ekjn7l.WorkspaceStreamEnvelope():
        return 'WorkspaceStreamEnvelope';
      case _i4zgsr0a.WorkspaceStreamEnvelopeKind():
        return 'WorkspaceStreamEnvelopeKind';
      case _ig40wm3p.WorkspaceSubscribeRequest():
        return 'WorkspaceSubscribeRequest';
      case _ivj0myfi.RecurringWorkerSchedule():
        return 'RecurringWorkerSchedule';
      case _ifhsy8zv.WorkerCoordinatorLease():
        return 'WorkerCoordinatorLease';
      case _ic7cyfzr.WorkspaceConversationContext():
        return 'WorkspaceConversationContext';
      case _i887etaa.DuplicateWorkspaceAgentRequest():
        return 'DuplicateWorkspaceAgentRequest';
      case _i1oaqjf3.DuplicateWorkspaceItemRequest():
        return 'DuplicateWorkspaceItemRequest';
      case _io0q4g8e.MutateWorkspaceCredentialRequest():
        return 'MutateWorkspaceCredentialRequest';
      case _ipy8xct6.MutateWorkspaceCredentialResponse():
        return 'MutateWorkspaceCredentialResponse';
      case _ipvegfbn.PatchWorkspaceStateRequest():
        return 'PatchWorkspaceStateRequest';
      case _ig93yftz.PatchWorkspaceStateResponse():
        return 'PatchWorkspaceStateResponse';
      case _ipxnqptw.PutWorkspaceSecretRequest():
        return 'PutWorkspaceSecretRequest';
      case _iavc361v.PutWorkspaceSecretResponse():
        return 'PutWorkspaceSecretResponse';
      case _iz7boq8w.ReadWorkspaceStateRequest():
        return 'ReadWorkspaceStateRequest';
      case _iqk6zto1.ReadWorkspaceStateResponse():
        return 'ReadWorkspaceStateResponse';
      case _i0456l9b.WorkspaceContentReport():
        return 'WorkspaceContentReport';
      case _i6ina439.WorkspaceHistoryPolicyRequest():
        return 'WorkspaceHistoryPolicyRequest';
      case _iveci0ok.WorkspaceHistoryRestoreRequest():
        return 'WorkspaceHistoryRestoreRequest';
      case _iolo6w4a.WorkspacePatchOperation():
        return 'WorkspacePatchOperation';
      case _ihbarnlu.WorkspacePatchOperationKind():
        return 'WorkspacePatchOperationKind';
      case _istj5rvl.WorkspaceRecordSummaryRequest():
        return 'WorkspaceRecordSummaryRequest';
      case _izw41l59.WorkspaceReferenceRecordRequest():
        return 'WorkspaceReferenceRecordRequest';
      case _i25xbz7v.WorkspaceReferenceTableRequest():
        return 'WorkspaceReferenceTableRequest';
      case _ib7agc3j.WorkspaceReferenceTargetRequest():
        return 'WorkspaceReferenceTargetRequest';
      case _iqzfyfs9.WorkspaceResource():
        return 'WorkspaceResource';
      case _i8d1xr9g.WorkspaceResourceKind():
        return 'WorkspaceResourceKind';
      case _iilez6xa.WorkspaceResourcePage():
        return 'WorkspaceResourcePage';
      case _i0vhsjed.WorkspaceResourcePageRequest():
        return 'WorkspaceResourcePageRequest';
      case _ihvrwgom.WorkspaceRevision():
        return 'WorkspaceRevision';
      case _iyjw9v2c.WorkspaceSecret():
        return 'WorkspaceSecret';
      case _iq96p1l9.WorkspaceSecretKind():
        return 'WorkspaceSecretKind';
      case _ioqbiy3d.WorkspaceSecretScope():
        return 'WorkspaceSecretScope';
      case _il63fuk7.WorkspaceTrashBatch():
        return 'WorkspaceTrashBatch';
      case _i49vb0x7.WorkspaceTrashRequest():
        return 'WorkspaceTrashRequest';
      case _i00jdb9n.WorkspaceViewMove():
        return 'WorkspaceViewMove';
      case _i90blryx.WorkspaceConnectedReadException():
        return 'WorkspaceConnectedReadException';
      case _i97j1as2.WorkspaceView():
        return 'WorkspaceView';
      case _ihx1e06e.WorkspaceViewListRequest():
        return 'WorkspaceViewListRequest';
      case _io73c0ad.WorkspaceViewSaveRequest():
        return 'WorkspaceViewSaveRequest';
      case _ib7b2bmq.AcceptWorkspaceInviteRequest():
        return 'AcceptWorkspaceInviteRequest';
      case _iyfjt29r.CloudWorkspace():
        return 'CloudWorkspace';
      case _i1uzipdf.CloudWorkspaceCapabilities():
        return 'CloudWorkspaceCapabilities';
      case _ixqnubu3.CloudWorkspaceDetail():
        return 'CloudWorkspaceDetail';
      case _ivydga9x.CloudWorkspaceErasureStatus():
        return 'CloudWorkspaceErasureStatus';
      case _ikaytupt.CloudWorkspaceErrorCode():
        return 'CloudWorkspaceErrorCode';
      case _iq0v59d3.CloudWorkspaceException():
        return 'CloudWorkspaceException';
      case _i4buxtw8.CloudWorkspaceInviteSummary():
        return 'CloudWorkspaceInviteSummary';
      case _i3c64tpx.CloudWorkspaceMemberSummary():
        return 'CloudWorkspaceMemberSummary';
      case _iqlfhfv2.CloudWorkspaceSummary():
        return 'CloudWorkspaceSummary';
      case _i2wx1hcz.CreateCloudWorkspaceRequest():
        return 'CreateCloudWorkspaceRequest';
      case _izpvgmoh.DeclineWorkspaceInviteRequest():
        return 'DeclineWorkspaceInviteRequest';
      case _irqsg6pc.DeleteCloudWorkspaceRequest():
        return 'DeleteCloudWorkspaceRequest';
      case _ik86166c.EraseCloudWorkspaceRequest():
        return 'EraseCloudWorkspaceRequest';
      case _i3slgemv.GetCloudWorkspaceDetailRequest():
        return 'GetCloudWorkspaceDetailRequest';
      case _iojw3n39.InviteWorkspaceMemberRequest():
        return 'InviteWorkspaceMemberRequest';
      case _i90hckxm.LeaveCloudWorkspaceRequest():
        return 'LeaveCloudWorkspaceRequest';
      case _ig64imxt.ListCloudWorkspaceInvitesRequest():
        return 'ListCloudWorkspaceInvitesRequest';
      case _iop4tnuf.ListWorkspaceMembersRequest():
        return 'ListWorkspaceMembersRequest';
      case _imuwa8ax.PendingWorkspaceInviteSummary():
        return 'PendingWorkspaceInviteSummary';
      case _ioya5p5j.RemoveWorkspaceMemberRequest():
        return 'RemoveWorkspaceMemberRequest';
      case _ifsfc78n.RenameCloudWorkspaceRequest():
        return 'RenameCloudWorkspaceRequest';
      case _ivko4e0f.RenewWorkspaceInviteRequest():
        return 'RenewWorkspaceInviteRequest';
      case _iber7w4r.RetryCloudWorkspaceErasureRequest():
        return 'RetryCloudWorkspaceErasureRequest';
      case _iwlbozzh.RevokeWorkspaceInviteRequest():
        return 'RevokeWorkspaceInviteRequest';
      case _i7ana9ux.TransferCloudWorkspaceOwnershipRequest():
        return 'TransferCloudWorkspaceOwnershipRequest';
      case _i2qmz98c.UpdateWorkspaceMemberRoleRequest():
        return 'UpdateWorkspaceMemberRoleRequest';
      case _ifp2sq2r.WorkspaceAuditRecord():
        return 'WorkspaceAuditRecord';
      case _iu5zc1k0.WorkspaceErasureRequest():
        return 'WorkspaceErasureRequest';
      case _ivvnnphu.WorkspaceEvent():
        return 'WorkspaceEvent';
      case _ilpykuxc.WorkspaceInvite():
        return 'WorkspaceInvite';
      case _i56tb1yu.WorkspaceMember():
        return 'WorkspaceMember';
      case _ia614g7d.WorkspaceMutationReceipt():
        return 'WorkspaceMutationReceipt';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'AccountSummary') {
      return deserialize<_i0kh9vnq.AccountSummary>(data['data']);
    }
    if (dataClassName == 'AgentCatalogItem') {
      return deserialize<_iczr9u8f.AgentCatalogItem>(data['data']);
    }
    if (dataClassName == 'AgentCatalogPage') {
      return deserialize<_ib4whsrz.AgentCatalogPage>(data['data']);
    }
    if (dataClassName == 'AgentCatalogStatus') {
      return deserialize<_i0h0m7az.AgentCatalogStatus>(data['data']);
    }
    if (dataClassName == 'AgentCatalogType') {
      return deserialize<_icsw3jh1.AgentCatalogType>(data['data']);
    }
    if (dataClassName == 'AgentCatalogVisibility') {
      return deserialize<_izubbx9m.AgentCatalogVisibility>(data['data']);
    }
    if (dataClassName == 'GetAgentResourcesRequest') {
      return deserialize<_i84solqu.GetAgentResourcesRequest>(data['data']);
    }
    if (dataClassName == 'ListAgentsRequest') {
      return deserialize<_ilueer9m.ListAgentsRequest>(data['data']);
    }
    if (dataClassName == 'BackgroundWorkRecord') {
      return deserialize<_i76zqh14.BackgroundWorkRecord>(data['data']);
    }
    if (dataClassName == 'BackgroundWorkView') {
      return deserialize<_ikckz8j1.BackgroundWorkView>(data['data']);
    }
    if (dataClassName == 'BookmarkMessageRequest') {
      return deserialize<_ihrj16d1.BookmarkMessageRequest>(data['data']);
    }
    if (dataClassName == 'CancelTurnRequest') {
      return deserialize<_iarqshx6.CancelTurnRequest>(data['data']);
    }
    if (dataClassName == 'CloudProviderConsentState') {
      return deserialize<_ico4fmpw.CloudProviderConsentState>(data['data']);
    }
    if (dataClassName == 'CloudProviderDisclosure') {
      return deserialize<_icatmm0a.CloudProviderDisclosure>(data['data']);
    }
    if (dataClassName == 'CloudProviderGrant') {
      return deserialize<_iusxzhw9.CloudProviderGrant>(data['data']);
    }
    if (dataClassName == 'CompactConversationRequest') {
      return deserialize<_isyd7s84.CompactConversationRequest>(data['data']);
    }
    if (dataClassName == 'ConnectorWrite') {
      return deserialize<_ik5xiz1a.ConnectorWrite>(data['data']);
    }
    if (dataClassName == 'ContinueConversationRequest') {
      return deserialize<_ialxa16r.ContinueConversationRequest>(data['data']);
    }
    if (dataClassName == 'ContinueTurnRequest') {
      return deserialize<_iwrs6sde.ContinueTurnRequest>(data['data']);
    }
    if (dataClassName == 'Conversation') {
      return deserialize<_iivijtsr.Conversation>(data['data']);
    }
    if (dataClassName == 'ConversationErrorCode') {
      return deserialize<_iz6esn7o.ConversationErrorCode>(data['data']);
    }
    if (dataClassName == 'ConversationEvent') {
      return deserialize<_i77s958n.ConversationEvent>(data['data']);
    }
    if (dataClassName == 'ConversationEventType') {
      return deserialize<_i5gn99j4.ConversationEventType>(data['data']);
    }
    if (dataClassName == 'ConversationException') {
      return deserialize<_i4box1gt.ConversationException>(data['data']);
    }
    if (dataClassName == 'ConversationExecution') {
      return deserialize<_iznwbo5b.ConversationExecution>(data['data']);
    }
    if (dataClassName == 'ConversationExecutionView') {
      return deserialize<_ij9w9f8d.ConversationExecutionView>(data['data']);
    }
    if (dataClassName == 'ConversationJob') {
      return deserialize<_iq1eovrr.ConversationJob>(data['data']);
    }
    if (dataClassName == 'ConversationLabel') {
      return deserialize<_ifp5ysfq.ConversationLabel>(data['data']);
    }
    if (dataClassName == 'ConversationLabelAssignment') {
      return deserialize<_ixuinp9e.ConversationLabelAssignment>(data['data']);
    }
    if (dataClassName == 'ConversationLabelSummary') {
      return deserialize<_ibysc3rh.ConversationLabelSummary>(data['data']);
    }
    if (dataClassName == 'ConversationMessage') {
      return deserialize<_ibea51bx.ConversationMessage>(data['data']);
    }
    if (dataClassName == 'ConversationMessageSearchResult') {
      return deserialize<_iz9vdf0f.ConversationMessageSearchResult>(
        data['data'],
      );
    }
    if (dataClassName == 'ConversationMessageView') {
      return deserialize<_iutotoh6.ConversationMessageView>(data['data']);
    }
    if (dataClassName == 'ConversationMutationResult') {
      return deserialize<_iz02ruas.ConversationMutationResult>(data['data']);
    }
    if (dataClassName == 'ConversationPage') {
      return deserialize<_icl1rfiv.ConversationPage>(data['data']);
    }
    if (dataClassName == 'ConversationProjectionView') {
      return deserialize<_icx9bns3.ConversationProjectionView>(data['data']);
    }
    if (dataClassName == 'ConversationSnapshot') {
      return deserialize<_i4omaws8.ConversationSnapshot>(data['data']);
    }
    if (dataClassName == 'ConversationStreamEvent') {
      return deserialize<_irrmkjcu.ConversationStreamEvent>(data['data']);
    }
    if (dataClassName == 'ConversationSubscribeRequest') {
      return deserialize<_i6hxcode.ConversationSubscribeRequest>(data['data']);
    }
    if (dataClassName == 'ConversationSummary') {
      return deserialize<_i7a0mfc5.ConversationSummary>(data['data']);
    }
    if (dataClassName == 'ConversationToolCall') {
      return deserialize<_iflac717.ConversationToolCall>(data['data']);
    }
    if (dataClassName == 'ConversationToolCallView') {
      return deserialize<_ic5ojtne.ConversationToolCallView>(data['data']);
    }
    if (dataClassName == 'ConversationTurn') {
      return deserialize<_i7mmki1w.ConversationTurn>(data['data']);
    }
    if (dataClassName == 'ConversationTurnView') {
      return deserialize<_ir5w321b.ConversationTurnView>(data['data']);
    }
    if (dataClassName == 'ConversationUsage') {
      return deserialize<_iii6xlqw.ConversationUsage>(data['data']);
    }
    if (dataClassName == 'CreateConversationLabelRequest') {
      return deserialize<_ib1rcjiw.CreateConversationLabelRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'CreateConversationRequest') {
      return deserialize<_i4shnjby.CreateConversationRequest>(data['data']);
    }
    if (dataClassName == 'DeleteConversationLabelRequest') {
      return deserialize<_i71gm7a6.DeleteConversationLabelRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'DeleteConversationRequest') {
      return deserialize<_iqsppx3t.DeleteConversationRequest>(data['data']);
    }
    if (dataClassName == 'DetachToolCallRequest') {
      return deserialize<_iibrmzly.DetachToolCallRequest>(data['data']);
    }
    if (dataClassName == 'EditPendingConversationMessageRequest') {
      return deserialize<_iybdpw96.EditPendingConversationMessageRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ForkConversationRequest') {
      return deserialize<_i4amghcc.ForkConversationRequest>(data['data']);
    }
    if (dataClassName == 'GetConversationRequest') {
      return deserialize<_ixb0z1tn.GetConversationRequest>(data['data']);
    }
    if (dataClassName == 'GetTurnRequest') {
      return deserialize<_ilyvwvdb.GetTurnRequest>(data['data']);
    }
    if (dataClassName == 'ListBackgroundWorksRequest') {
      return deserialize<_i8d22946.ListBackgroundWorksRequest>(data['data']);
    }
    if (dataClassName == 'ListConversationLabelsRequest') {
      return deserialize<_i7gf0at6.ListConversationLabelsRequest>(data['data']);
    }
    if (dataClassName == 'ListConversationMessagesRequest') {
      return deserialize<_it91nt4l.ListConversationMessagesRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ListConversationsRequest') {
      return deserialize<_itcpel99.ListConversationsRequest>(data['data']);
    }
    if (dataClassName == 'ListMessageBookmarksRequest') {
      return deserialize<_ii5kz2rj.ListMessageBookmarksRequest>(data['data']);
    }
    if (dataClassName == 'MessageBookmark') {
      return deserialize<_i7h0nodu.MessageBookmark>(data['data']);
    }
    if (dataClassName == 'MessageBookmarkView') {
      return deserialize<_i3vkah52.MessageBookmarkView>(data['data']);
    }
    if (dataClassName == 'ProviderAdmission') {
      return deserialize<_i32k4voa.ProviderAdmission>(data['data']);
    }
    if (dataClassName == 'ProviderAdmissionLock') {
      return deserialize<_ih2np1vh.ProviderAdmissionLock>(data['data']);
    }
    if (dataClassName == 'ProviderAdmissionReservation') {
      return deserialize<_i7moywui.ProviderAdmissionReservation>(data['data']);
    }
    if (dataClassName == 'QueueConversationMessageRequest') {
      return deserialize<_ido51m94.QueueConversationMessageRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'RemovePendingConversationMessageRequest') {
      return deserialize<_iy526sio.RemovePendingConversationMessageRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'RenameConversationLabelRequest') {
      return deserialize<_iyxy6qz5.RenameConversationLabelRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ReorderPendingConversationMessageRequest') {
      return deserialize<_infbxzxr.ReorderPendingConversationMessageRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'RestoreConversationCheckpointRequest') {
      return deserialize<_ia1pnkb0.RestoreConversationCheckpointRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'SearchConversationMessagesRequest') {
      return deserialize<_iajm9iqs.SearchConversationMessagesRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'SetConversationLabelsRequest') {
      return deserialize<_ibcr547f.SetConversationLabelsRequest>(data['data']);
    }
    if (dataClassName == 'StartTurnRequest') {
      return deserialize<_iocu6u94.StartTurnRequest>(data['data']);
    }
    if (dataClassName == 'StartTurnResult') {
      return deserialize<_iw8le0j7.StartTurnResult>(data['data']);
    }
    if (dataClassName == 'StopBackgroundWorkRequest') {
      return deserialize<_i4yes7gs.StopBackgroundWorkRequest>(data['data']);
    }
    if (dataClassName == 'StopConversationRequest') {
      return deserialize<_i4cgq7zt.StopConversationRequest>(data['data']);
    }
    if (dataClassName == 'SubmitToolDecisionBatchCall') {
      return deserialize<_ir42bm8f.SubmitToolDecisionBatchCall>(data['data']);
    }
    if (dataClassName == 'SubmitToolDecisionBatchRequest') {
      return deserialize<_itvwh93k.SubmitToolDecisionBatchRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'SubmitToolDecisionBatchResult') {
      return deserialize<_iab6jpet.SubmitToolDecisionBatchResult>(data['data']);
    }
    if (dataClassName == 'SubmitToolDecisionRequest') {
      return deserialize<_inla43mu.SubmitToolDecisionRequest>(data['data']);
    }
    if (dataClassName == 'TurnSnapshot') {
      return deserialize<_ih4jnnah.TurnSnapshot>(data['data']);
    }
    if (dataClassName == 'UnbookmarkMessageRequest') {
      return deserialize<_ity1hrw2.UnbookmarkMessageRequest>(data['data']);
    }
    if (dataClassName == 'UpdateConversationRequest') {
      return deserialize<_ihs4d7mz.UpdateConversationRequest>(data['data']);
    }
    if (dataClassName == 'UpdateConversationSettingsRequest') {
      return deserialize<_i8unm495.UpdateConversationSettingsRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'McpCatalogConnectionOption') {
      return deserialize<_ifinrrle.McpCatalogConnectionOption>(data['data']);
    }
    if (dataClassName == 'McpCatalogCredentialField') {
      return deserialize<_ih7e7tg6.McpCatalogCredentialField>(data['data']);
    }
    if (dataClassName == 'McpCatalogEntry') {
      return deserialize<_iuef8xcy.McpCatalogEntry>(data['data']);
    }
    if (dataClassName == 'McpCatalogListing') {
      return deserialize<_i1plf9k0.McpCatalogListing>(data['data']);
    }
    if (dataClassName == 'CreateMcpServerRequest') {
      return deserialize<_i6hg2xtf.CreateMcpServerRequest>(data['data']);
    }
    if (dataClassName == 'CreateMcpServerResult') {
      return deserialize<_ihyupc89.CreateMcpServerResult>(data['data']);
    }
    if (dataClassName == 'DeleteMcpServerRequest') {
      return deserialize<_iabui7vl.DeleteMcpServerRequest>(data['data']);
    }
    if (dataClassName == 'DiscoverMcpServerRequest') {
      return deserialize<_ilmfigs5.DiscoverMcpServerRequest>(data['data']);
    }
    if (dataClassName == 'DiscoverMcpServerResult') {
      return deserialize<_i5i328k3.DiscoverMcpServerResult>(data['data']);
    }
    if (dataClassName == 'DiscoveredMcpTool') {
      return deserialize<_igzjg3pi.DiscoveredMcpTool>(data['data']);
    }
    if (dataClassName == 'McpServerHealth') {
      return deserialize<_iw1ftww6.McpServerHealth>(data['data']);
    }
    if (dataClassName == 'VerifyMcpServerRequest') {
      return deserialize<_ic37m0ag.VerifyMcpServerRequest>(data['data']);
    }
    if (dataClassName == 'VerifyMcpServerResult') {
      return deserialize<_ig6h5o5u.VerifyMcpServerResult>(data['data']);
    }
    if (dataClassName == 'ApiModel') {
      return deserialize<_i8ct1fsr.ApiModel>(data['data']);
    }
    if (dataClassName == 'ApiModelProvider') {
      return deserialize<_ioo5yu9z.ApiModelProvider>(data['data']);
    }
    if (dataClassName == 'CreateModelConnectionRequest') {
      return deserialize<_i4akrsd1.CreateModelConnectionRequest>(data['data']);
    }
    if (dataClassName == 'DeleteModelConnectionRequest') {
      return deserialize<_im8o8464.DeleteModelConnectionRequest>(data['data']);
    }
    if (dataClassName == 'ListModelConnectionsRequest') {
      return deserialize<_iuwdkoab.ListModelConnectionsRequest>(data['data']);
    }
    if (dataClassName == 'ListRecentModelSelectionsRequest') {
      return deserialize<_i1bpxcgb.ListRecentModelSelectionsRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ListWorkspaceModelSelectionsRequest') {
      return deserialize<_i926jgxf.ListWorkspaceModelSelectionsRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ModelConnectionView') {
      return deserialize<_ikk9qcnz.ModelConnectionView>(data['data']);
    }
    if (dataClassName == 'ModelSyncResult') {
      return deserialize<_il1l34li.ModelSyncResult>(data['data']);
    }
    if (dataClassName == 'RecentModelSelection') {
      return deserialize<_idnhust5.RecentModelSelection>(data['data']);
    }
    if (dataClassName == 'RecordRecentModelSelectionRequest') {
      return deserialize<_igm745lu.RecordRecentModelSelectionRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'TestAndSyncModelConnectionRequest') {
      return deserialize<_ixyi2mo6.TestAndSyncModelConnectionRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'UpdateModelConnectionRequest') {
      return deserialize<_iw5yf4pd.UpdateModelConnectionRequest>(data['data']);
    }
    if (dataClassName == 'UpdateWorkspaceModelSelectionPolicyRequest') {
      return deserialize<_izwfsoeu.UpdateWorkspaceModelSelectionPolicyRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'VerifyModelConnectionRequest') {
      return deserialize<_ic2lxbsg.VerifyModelConnectionRequest>(data['data']);
    }
    if (dataClassName == 'VerifyModelConnectionResult') {
      return deserialize<_ibj3h7po.VerifyModelConnectionResult>(data['data']);
    }
    if (dataClassName == 'WorkspaceModelConnection') {
      return deserialize<_ihf3aqrg.WorkspaceModelConnection>(data['data']);
    }
    if (dataClassName == 'WorkspaceModelSelectionToolSamplingPolicy') {
      return deserialize<_i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceModelSelectionView') {
      return deserialize<_i2zocl9o.WorkspaceModelSelectionView>(data['data']);
    }
    if (dataClassName == 'BeginUploadRequest') {
      return deserialize<_ii7xucwd.BeginUploadRequest>(data['data']);
    }
    if (dataClassName == 'BeginUploadResult') {
      return deserialize<_iy4az4cb.BeginUploadResult>(data['data']);
    }
    if (dataClassName == 'CompleteUploadRequest') {
      return deserialize<_ip871ox8.CompleteUploadRequest>(data['data']);
    }
    if (dataClassName == 'DeleteObjectRequest') {
      return deserialize<_iae520xs.DeleteObjectRequest>(data['data']);
    }
    if (dataClassName == 'GetDownloadRequest') {
      return deserialize<_i99cztt4.GetDownloadRequest>(data['data']);
    }
    if (dataClassName == 'GetDownloadResult') {
      return deserialize<_ip02joz1.GetDownloadResult>(data['data']);
    }
    if (dataClassName == 'ObjectDeletion') {
      return deserialize<_ii2nljpm.ObjectDeletion>(data['data']);
    }
    if (dataClassName == 'ObjectErrorCode') {
      return deserialize<_ivy9wxc7.ObjectErrorCode>(data['data']);
    }
    if (dataClassName == 'ObjectException') {
      return deserialize<_i4o8es85.ObjectException>(data['data']);
    }
    if (dataClassName == 'ObjectReference') {
      return deserialize<_ino5s3hv.ObjectReference>(data['data']);
    }
    if (dataClassName == 'ObjectResult') {
      return deserialize<_is4lmm7s.ObjectResult>(data['data']);
    }
    if (dataClassName == 'ObjectUpload') {
      return deserialize<_i6zmsyes.ObjectUpload>(data['data']);
    }
    if (dataClassName == 'WorkspaceObject') {
      return deserialize<_i52p5grh.WorkspaceObject>(data['data']);
    }
    if (dataClassName == 'CreateSkillResourceRequest') {
      return deserialize<_izb0w3ju.CreateSkillResourceRequest>(data['data']);
    }
    if (dataClassName == 'DeleteSkillResourceRequest') {
      return deserialize<_if1jjut9.DeleteSkillResourceRequest>(data['data']);
    }
    if (dataClassName == 'GetSkillResourceRequest') {
      return deserialize<_io015z1p.GetSkillResourceRequest>(data['data']);
    }
    if (dataClassName == 'ListSkillResourcesRequest') {
      return deserialize<_iur8dzti.ListSkillResourcesRequest>(data['data']);
    }
    if (dataClassName == 'SkillResource') {
      return deserialize<_injkqvvw.SkillResource>(data['data']);
    }
    if (dataClassName == 'SkillResourceView') {
      return deserialize<_ijpixh1a.SkillResourceView>(data['data']);
    }
    if (dataClassName == 'UpdateSkillResourceRequest') {
      return deserialize<_i7qp26ki.UpdateSkillResourceRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceStreamEnvelope') {
      return deserialize<_i0ekjn7l.WorkspaceStreamEnvelope>(data['data']);
    }
    if (dataClassName == 'WorkspaceStreamEnvelopeKind') {
      return deserialize<_i4zgsr0a.WorkspaceStreamEnvelopeKind>(data['data']);
    }
    if (dataClassName == 'WorkspaceSubscribeRequest') {
      return deserialize<_ig40wm3p.WorkspaceSubscribeRequest>(data['data']);
    }
    if (dataClassName == 'RecurringWorkerSchedule') {
      return deserialize<_ivj0myfi.RecurringWorkerSchedule>(data['data']);
    }
    if (dataClassName == 'WorkerCoordinatorLease') {
      return deserialize<_ifhsy8zv.WorkerCoordinatorLease>(data['data']);
    }
    if (dataClassName == 'WorkspaceConversationContext') {
      return deserialize<_ic7cyfzr.WorkspaceConversationContext>(data['data']);
    }
    if (dataClassName == 'DuplicateWorkspaceAgentRequest') {
      return deserialize<_i887etaa.DuplicateWorkspaceAgentRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'DuplicateWorkspaceItemRequest') {
      return deserialize<_i1oaqjf3.DuplicateWorkspaceItemRequest>(data['data']);
    }
    if (dataClassName == 'MutateWorkspaceCredentialRequest') {
      return deserialize<_io0q4g8e.MutateWorkspaceCredentialRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'MutateWorkspaceCredentialResponse') {
      return deserialize<_ipy8xct6.MutateWorkspaceCredentialResponse>(
        data['data'],
      );
    }
    if (dataClassName == 'PatchWorkspaceStateRequest') {
      return deserialize<_ipvegfbn.PatchWorkspaceStateRequest>(data['data']);
    }
    if (dataClassName == 'PatchWorkspaceStateResponse') {
      return deserialize<_ig93yftz.PatchWorkspaceStateResponse>(data['data']);
    }
    if (dataClassName == 'PutWorkspaceSecretRequest') {
      return deserialize<_ipxnqptw.PutWorkspaceSecretRequest>(data['data']);
    }
    if (dataClassName == 'PutWorkspaceSecretResponse') {
      return deserialize<_iavc361v.PutWorkspaceSecretResponse>(data['data']);
    }
    if (dataClassName == 'ReadWorkspaceStateRequest') {
      return deserialize<_iz7boq8w.ReadWorkspaceStateRequest>(data['data']);
    }
    if (dataClassName == 'ReadWorkspaceStateResponse') {
      return deserialize<_iqk6zto1.ReadWorkspaceStateResponse>(data['data']);
    }
    if (dataClassName == 'WorkspaceContentReport') {
      return deserialize<_i0456l9b.WorkspaceContentReport>(data['data']);
    }
    if (dataClassName == 'WorkspaceHistoryPolicyRequest') {
      return deserialize<_i6ina439.WorkspaceHistoryPolicyRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceHistoryRestoreRequest') {
      return deserialize<_iveci0ok.WorkspaceHistoryRestoreRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspacePatchOperation') {
      return deserialize<_iolo6w4a.WorkspacePatchOperation>(data['data']);
    }
    if (dataClassName == 'WorkspacePatchOperationKind') {
      return deserialize<_ihbarnlu.WorkspacePatchOperationKind>(data['data']);
    }
    if (dataClassName == 'WorkspaceRecordSummaryRequest') {
      return deserialize<_istj5rvl.WorkspaceRecordSummaryRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceReferenceRecordRequest') {
      return deserialize<_izw41l59.WorkspaceReferenceRecordRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceReferenceTableRequest') {
      return deserialize<_i25xbz7v.WorkspaceReferenceTableRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceReferenceTargetRequest') {
      return deserialize<_ib7agc3j.WorkspaceReferenceTargetRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceResource') {
      return deserialize<_iqzfyfs9.WorkspaceResource>(data['data']);
    }
    if (dataClassName == 'WorkspaceResourceKind') {
      return deserialize<_i8d1xr9g.WorkspaceResourceKind>(data['data']);
    }
    if (dataClassName == 'WorkspaceResourcePage') {
      return deserialize<_iilez6xa.WorkspaceResourcePage>(data['data']);
    }
    if (dataClassName == 'WorkspaceResourcePageRequest') {
      return deserialize<_i0vhsjed.WorkspaceResourcePageRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceRevision') {
      return deserialize<_ihvrwgom.WorkspaceRevision>(data['data']);
    }
    if (dataClassName == 'WorkspaceSecret') {
      return deserialize<_iyjw9v2c.WorkspaceSecret>(data['data']);
    }
    if (dataClassName == 'WorkspaceSecretKind') {
      return deserialize<_iq96p1l9.WorkspaceSecretKind>(data['data']);
    }
    if (dataClassName == 'WorkspaceSecretScope') {
      return deserialize<_ioqbiy3d.WorkspaceSecretScope>(data['data']);
    }
    if (dataClassName == 'WorkspaceTrashBatch') {
      return deserialize<_il63fuk7.WorkspaceTrashBatch>(data['data']);
    }
    if (dataClassName == 'WorkspaceTrashRequest') {
      return deserialize<_i49vb0x7.WorkspaceTrashRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceViewMove') {
      return deserialize<_i00jdb9n.WorkspaceViewMove>(data['data']);
    }
    if (dataClassName == 'WorkspaceConnectedReadException') {
      return deserialize<_i90blryx.WorkspaceConnectedReadException>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceView') {
      return deserialize<_i97j1as2.WorkspaceView>(data['data']);
    }
    if (dataClassName == 'WorkspaceViewListRequest') {
      return deserialize<_ihx1e06e.WorkspaceViewListRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceViewSaveRequest') {
      return deserialize<_io73c0ad.WorkspaceViewSaveRequest>(data['data']);
    }
    if (dataClassName == 'AcceptWorkspaceInviteRequest') {
      return deserialize<_ib7b2bmq.AcceptWorkspaceInviteRequest>(data['data']);
    }
    if (dataClassName == 'CloudWorkspace') {
      return deserialize<_iyfjt29r.CloudWorkspace>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceCapabilities') {
      return deserialize<_i1uzipdf.CloudWorkspaceCapabilities>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceDetail') {
      return deserialize<_ixqnubu3.CloudWorkspaceDetail>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceErasureStatus') {
      return deserialize<_ivydga9x.CloudWorkspaceErasureStatus>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceErrorCode') {
      return deserialize<_ikaytupt.CloudWorkspaceErrorCode>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceException') {
      return deserialize<_iq0v59d3.CloudWorkspaceException>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceInviteSummary') {
      return deserialize<_i4buxtw8.CloudWorkspaceInviteSummary>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceMemberSummary') {
      return deserialize<_i3c64tpx.CloudWorkspaceMemberSummary>(data['data']);
    }
    if (dataClassName == 'CloudWorkspaceSummary') {
      return deserialize<_iqlfhfv2.CloudWorkspaceSummary>(data['data']);
    }
    if (dataClassName == 'CreateCloudWorkspaceRequest') {
      return deserialize<_i2wx1hcz.CreateCloudWorkspaceRequest>(data['data']);
    }
    if (dataClassName == 'DeclineWorkspaceInviteRequest') {
      return deserialize<_izpvgmoh.DeclineWorkspaceInviteRequest>(data['data']);
    }
    if (dataClassName == 'DeleteCloudWorkspaceRequest') {
      return deserialize<_irqsg6pc.DeleteCloudWorkspaceRequest>(data['data']);
    }
    if (dataClassName == 'EraseCloudWorkspaceRequest') {
      return deserialize<_ik86166c.EraseCloudWorkspaceRequest>(data['data']);
    }
    if (dataClassName == 'GetCloudWorkspaceDetailRequest') {
      return deserialize<_i3slgemv.GetCloudWorkspaceDetailRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'InviteWorkspaceMemberRequest') {
      return deserialize<_iojw3n39.InviteWorkspaceMemberRequest>(data['data']);
    }
    if (dataClassName == 'LeaveCloudWorkspaceRequest') {
      return deserialize<_i90hckxm.LeaveCloudWorkspaceRequest>(data['data']);
    }
    if (dataClassName == 'ListCloudWorkspaceInvitesRequest') {
      return deserialize<_ig64imxt.ListCloudWorkspaceInvitesRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'ListWorkspaceMembersRequest') {
      return deserialize<_iop4tnuf.ListWorkspaceMembersRequest>(data['data']);
    }
    if (dataClassName == 'PendingWorkspaceInviteSummary') {
      return deserialize<_imuwa8ax.PendingWorkspaceInviteSummary>(data['data']);
    }
    if (dataClassName == 'RemoveWorkspaceMemberRequest') {
      return deserialize<_ioya5p5j.RemoveWorkspaceMemberRequest>(data['data']);
    }
    if (dataClassName == 'RenameCloudWorkspaceRequest') {
      return deserialize<_ifsfc78n.RenameCloudWorkspaceRequest>(data['data']);
    }
    if (dataClassName == 'RenewWorkspaceInviteRequest') {
      return deserialize<_ivko4e0f.RenewWorkspaceInviteRequest>(data['data']);
    }
    if (dataClassName == 'RetryCloudWorkspaceErasureRequest') {
      return deserialize<_iber7w4r.RetryCloudWorkspaceErasureRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'RevokeWorkspaceInviteRequest') {
      return deserialize<_iwlbozzh.RevokeWorkspaceInviteRequest>(data['data']);
    }
    if (dataClassName == 'TransferCloudWorkspaceOwnershipRequest') {
      return deserialize<_i7ana9ux.TransferCloudWorkspaceOwnershipRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'UpdateWorkspaceMemberRoleRequest') {
      return deserialize<_i2qmz98c.UpdateWorkspaceMemberRoleRequest>(
        data['data'],
      );
    }
    if (dataClassName == 'WorkspaceAuditRecord') {
      return deserialize<_ifp2sq2r.WorkspaceAuditRecord>(data['data']);
    }
    if (dataClassName == 'WorkspaceErasureRequest') {
      return deserialize<_iu5zc1k0.WorkspaceErasureRequest>(data['data']);
    }
    if (dataClassName == 'WorkspaceEvent') {
      return deserialize<_ivvnnphu.WorkspaceEvent>(data['data']);
    }
    if (dataClassName == 'WorkspaceInvite') {
      return deserialize<_ilpykuxc.WorkspaceInvite>(data['data']);
    }
    if (dataClassName == 'WorkspaceMember') {
      return deserialize<_i56tb1yu.WorkspaceMember>(data['data']);
    }
    if (dataClassName == 'WorkspaceMutationReceipt') {
      return deserialize<_ia614g7d.WorkspaceMutationReceipt>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iacs.Protocol().registerHostProtocol('auravibes', this);
    _iais.Protocol().registerHostProtocol('auravibes', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _i76zqh14.BackgroundWorkRecord:
        return _i76zqh14.BackgroundWorkRecord.t;
      case _ico4fmpw.CloudProviderConsentState:
        return _ico4fmpw.CloudProviderConsentState.t;
      case _iusxzhw9.CloudProviderGrant:
        return _iusxzhw9.CloudProviderGrant.t;
      case _ik5xiz1a.ConnectorWrite:
        return _ik5xiz1a.ConnectorWrite.t;
      case _iivijtsr.Conversation:
        return _iivijtsr.Conversation.t;
      case _i77s958n.ConversationEvent:
        return _i77s958n.ConversationEvent.t;
      case _iznwbo5b.ConversationExecution:
        return _iznwbo5b.ConversationExecution.t;
      case _iq1eovrr.ConversationJob:
        return _iq1eovrr.ConversationJob.t;
      case _ifp5ysfq.ConversationLabel:
        return _ifp5ysfq.ConversationLabel.t;
      case _ixuinp9e.ConversationLabelAssignment:
        return _ixuinp9e.ConversationLabelAssignment.t;
      case _ibea51bx.ConversationMessage:
        return _ibea51bx.ConversationMessage.t;
      case _iflac717.ConversationToolCall:
        return _iflac717.ConversationToolCall.t;
      case _i7mmki1w.ConversationTurn:
        return _i7mmki1w.ConversationTurn.t;
      case _iii6xlqw.ConversationUsage:
        return _iii6xlqw.ConversationUsage.t;
      case _i7h0nodu.MessageBookmark:
        return _i7h0nodu.MessageBookmark.t;
      case _i32k4voa.ProviderAdmission:
        return _i32k4voa.ProviderAdmission.t;
      case _ih2np1vh.ProviderAdmissionLock:
        return _ih2np1vh.ProviderAdmissionLock.t;
      case _i7moywui.ProviderAdmissionReservation:
        return _i7moywui.ProviderAdmissionReservation.t;
      case _iuef8xcy.McpCatalogEntry:
        return _iuef8xcy.McpCatalogEntry.t;
      case _i8ct1fsr.ApiModel:
        return _i8ct1fsr.ApiModel.t;
      case _ioo5yu9z.ApiModelProvider:
        return _ioo5yu9z.ApiModelProvider.t;
      case _idnhust5.RecentModelSelection:
        return _idnhust5.RecentModelSelection.t;
      case _ihf3aqrg.WorkspaceModelConnection:
        return _ihf3aqrg.WorkspaceModelConnection.t;
      case _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy:
        return _i8rogqzm.WorkspaceModelSelectionToolSamplingPolicy.t;
      case _ii2nljpm.ObjectDeletion:
        return _ii2nljpm.ObjectDeletion.t;
      case _ino5s3hv.ObjectReference:
        return _ino5s3hv.ObjectReference.t;
      case _i6zmsyes.ObjectUpload:
        return _i6zmsyes.ObjectUpload.t;
      case _i52p5grh.WorkspaceObject:
        return _i52p5grh.WorkspaceObject.t;
      case _injkqvvw.SkillResource:
        return _injkqvvw.SkillResource.t;
      case _ivj0myfi.RecurringWorkerSchedule:
        return _ivj0myfi.RecurringWorkerSchedule.t;
      case _ifhsy8zv.WorkerCoordinatorLease:
        return _ifhsy8zv.WorkerCoordinatorLease.t;
      case _ic7cyfzr.WorkspaceConversationContext:
        return _ic7cyfzr.WorkspaceConversationContext.t;
      case _i0456l9b.WorkspaceContentReport:
        return _i0456l9b.WorkspaceContentReport.t;
      case _iqzfyfs9.WorkspaceResource:
        return _iqzfyfs9.WorkspaceResource.t;
      case _ihvrwgom.WorkspaceRevision:
        return _ihvrwgom.WorkspaceRevision.t;
      case _iyjw9v2c.WorkspaceSecret:
        return _iyjw9v2c.WorkspaceSecret.t;
      case _il63fuk7.WorkspaceTrashBatch:
        return _il63fuk7.WorkspaceTrashBatch.t;
      case _i97j1as2.WorkspaceView:
        return _i97j1as2.WorkspaceView.t;
      case _iyfjt29r.CloudWorkspace:
        return _iyfjt29r.CloudWorkspace.t;
      case _ifp2sq2r.WorkspaceAuditRecord:
        return _ifp2sq2r.WorkspaceAuditRecord.t;
      case _iu5zc1k0.WorkspaceErasureRequest:
        return _iu5zc1k0.WorkspaceErasureRequest.t;
      case _ivvnnphu.WorkspaceEvent:
        return _ivvnnphu.WorkspaceEvent.t;
      case _ilpykuxc.WorkspaceInvite:
        return _ilpykuxc.WorkspaceInvite.t;
      case _i56tb1yu.WorkspaceMember:
        return _i56tb1yu.WorkspaceMember.t;
      case _ia614g7d.WorkspaceMutationReceipt:
        return _ia614g7d.WorkspaceMutationReceipt.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'auravibes';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}

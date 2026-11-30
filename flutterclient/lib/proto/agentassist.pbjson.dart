// This is a generated file - do not edit.
//
// Generated from agentassist.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use textContentDescriptor instead')
const TextContent$json = {
  '1': 'TextContent',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 9, '10': 'type'},
    {'1': 'text', '3': 2, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `TextContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List textContentDescriptor = $convert.base64Decode(
    'CgtUZXh0Q29udGVudBISCgR0eXBlGAEgASgJUgR0eXBlEhIKBHRleHQYAiABKAlSBHRleHQ=');

@$core.Deprecated('Use imageContentDescriptor instead')
const ImageContent$json = {
  '1': 'ImageContent',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 9, '10': 'type'},
    {'1': 'data', '3': 2, '4': 1, '5': 9, '10': 'data'},
    {'1': 'mime_type', '3': 3, '4': 1, '5': 9, '10': 'mimeType'},
  ],
};

/// Descriptor for `ImageContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List imageContentDescriptor = $convert.base64Decode(
    'CgxJbWFnZUNvbnRlbnQSEgoEdHlwZRgBIAEoCVIEdHlwZRISCgRkYXRhGAIgASgJUgRkYXRhEh'
    'sKCW1pbWVfdHlwZRgDIAEoCVIIbWltZVR5cGU=');

@$core.Deprecated('Use audioContentDescriptor instead')
const AudioContent$json = {
  '1': 'AudioContent',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 9, '10': 'type'},
    {'1': 'data', '3': 2, '4': 1, '5': 9, '10': 'data'},
    {'1': 'mime_type', '3': 3, '4': 1, '5': 9, '10': 'mimeType'},
  ],
};

/// Descriptor for `AudioContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List audioContentDescriptor = $convert.base64Decode(
    'CgxBdWRpb0NvbnRlbnQSEgoEdHlwZRgBIAEoCVIEdHlwZRISCgRkYXRhGAIgASgJUgRkYXRhEh'
    'sKCW1pbWVfdHlwZRgDIAEoCVIIbWltZVR5cGU=');

@$core.Deprecated('Use embeddedResourceDescriptor instead')
const EmbeddedResource$json = {
  '1': 'EmbeddedResource',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 9, '10': 'type'},
    {'1': 'uri', '3': 2, '4': 1, '5': 9, '10': 'uri'},
    {'1': 'mime_type', '3': 3, '4': 1, '5': 9, '10': 'mimeType'},
    {'1': 'data', '3': 4, '4': 1, '5': 12, '10': 'data'},
  ],
};

/// Descriptor for `EmbeddedResource`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List embeddedResourceDescriptor = $convert.base64Decode(
    'ChBFbWJlZGRlZFJlc291cmNlEhIKBHR5cGUYASABKAlSBHR5cGUSEAoDdXJpGAIgASgJUgN1cm'
    'kSGwoJbWltZV90eXBlGAMgASgJUghtaW1lVHlwZRISCgRkYXRhGAQgASgMUgRkYXRh');

@$core.Deprecated('Use mcpResultContentDescriptor instead')
const McpResultContent$json = {
  '1': 'McpResultContent',
  '2': [
    {'1': 'type', '3': 1, '4': 1, '5': 5, '10': 'type'},
    {
      '1': 'text',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.TextContent',
      '10': 'text'
    },
    {
      '1': 'image',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ImageContent',
      '10': 'image'
    },
    {
      '1': 'audio',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.AudioContent',
      '10': 'audio'
    },
    {
      '1': 'embedded_resource',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.EmbeddedResource',
      '10': 'embeddedResource'
    },
  ],
};

/// Descriptor for `McpResultContent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpResultContentDescriptor = $convert.base64Decode(
    'ChBNY3BSZXN1bHRDb250ZW50EhIKBHR5cGUYASABKAVSBHR5cGUSMQoEdGV4dBgCIAEoCzIdLm'
    'FnZW50YXNzaXN0cHJvdG8uVGV4dENvbnRlbnRSBHRleHQSNAoFaW1hZ2UYAyABKAsyHi5hZ2Vu'
    'dGFzc2lzdHByb3RvLkltYWdlQ29udGVudFIFaW1hZ2USNAoFYXVkaW8YBCABKAsyHi5hZ2VudG'
    'Fzc2lzdHByb3RvLkF1ZGlvQ29udGVudFIFYXVkaW8STwoRZW1iZWRkZWRfcmVzb3VyY2UYBSAB'
    'KAsyIi5hZ2VudGFzc2lzdHByb3RvLkVtYmVkZGVkUmVzb3VyY2VSEGVtYmVkZGVkUmVzb3VyY2'
    'U=');

@$core.Deprecated('Use msgEmptyDescriptor instead')
const MsgEmpty$json = {
  '1': 'MsgEmpty',
};

/// Descriptor for `MsgEmpty`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List msgEmptyDescriptor =
    $convert.base64Decode('CghNc2dFbXB0eQ==');

@$core.Deprecated('Use optionDescriptor instead')
const Option$json = {
  '1': 'Option',
  '2': [
    {'1': 'label', '3': 1, '4': 1, '5': 9, '10': 'label'},
    {'1': 'description', '3': 2, '4': 1, '5': 9, '10': 'description'},
  ],
};

/// Descriptor for `Option`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List optionDescriptor = $convert.base64Decode(
    'CgZPcHRpb24SFAoFbGFiZWwYASABKAlSBWxhYmVsEiAKC2Rlc2NyaXB0aW9uGAIgASgJUgtkZX'
    'NjcmlwdGlvbg==');

@$core.Deprecated('Use questionDescriptor instead')
const Question$json = {
  '1': 'Question',
  '2': [
    {'1': 'question', '3': 1, '4': 1, '5': 9, '10': 'question'},
    {'1': 'header', '3': 2, '4': 1, '5': 9, '10': 'header'},
    {
      '1': 'options',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.Option',
      '10': 'options'
    },
    {'1': 'multiple', '3': 4, '4': 1, '5': 8, '10': 'multiple'},
    {'1': 'custom', '3': 5, '4': 1, '5': 8, '10': 'custom'},
  ],
};

/// Descriptor for `Question`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List questionDescriptor = $convert.base64Decode(
    'CghRdWVzdGlvbhIaCghxdWVzdGlvbhgBIAEoCVIIcXVlc3Rpb24SFgoGaGVhZGVyGAIgASgJUg'
    'ZoZWFkZXISMgoHb3B0aW9ucxgDIAMoCzIYLmFnZW50YXNzaXN0cHJvdG8uT3B0aW9uUgdvcHRp'
    'b25zEhoKCG11bHRpcGxlGAQgASgIUghtdWx0aXBsZRIWCgZjdXN0b20YBSABKAhSBmN1c3RvbQ'
    '==');

@$core.Deprecated('Use mcpAskQuestionRequestDescriptor instead')
const McpAskQuestionRequest$json = {
  '1': 'McpAskQuestionRequest',
  '2': [
    {'1': 'ProjectDirectory', '3': 1, '4': 1, '5': 9, '10': 'ProjectDirectory'},
    {
      '1': 'Question',
      '3': 2,
      '4': 1,
      '5': 9,
      '8': {'3': true},
      '10': 'Question',
    },
    {'1': 'Timeout', '3': 3, '4': 1, '5': 5, '10': 'Timeout'},
    {'1': 'AgentName', '3': 4, '4': 1, '5': 9, '10': 'AgentName'},
    {
      '1': 'ReasoningModelName',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'ReasoningModelName'
    },
    {'1': 'McpClientName', '3': 6, '4': 1, '5': 9, '10': 'McpClientName'},
    {
      '1': 'Questions',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.Question',
      '10': 'Questions'
    },
  ],
};

/// Descriptor for `McpAskQuestionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpAskQuestionRequestDescriptor = $convert.base64Decode(
    'ChVNY3BBc2tRdWVzdGlvblJlcXVlc3QSKgoQUHJvamVjdERpcmVjdG9yeRgBIAEoCVIQUHJvam'
    'VjdERpcmVjdG9yeRIeCghRdWVzdGlvbhgCIAEoCUICGAFSCFF1ZXN0aW9uEhgKB1RpbWVvdXQY'
    'AyABKAVSB1RpbWVvdXQSHAoJQWdlbnROYW1lGAQgASgJUglBZ2VudE5hbWUSLgoSUmVhc29uaW'
    '5nTW9kZWxOYW1lGAUgASgJUhJSZWFzb25pbmdNb2RlbE5hbWUSJAoNTWNwQ2xpZW50TmFtZRgG'
    'IAEoCVINTWNwQ2xpZW50TmFtZRI4CglRdWVzdGlvbnMYByADKAsyGi5hZ2VudGFzc2lzdHByb3'
    'RvLlF1ZXN0aW9uUglRdWVzdGlvbnM=');

@$core.Deprecated('Use askQuestionRequestDescriptor instead')
const AskQuestionRequest$json = {
  '1': 'AskQuestionRequest',
  '2': [
    {'1': 'ID', '3': 1, '4': 1, '5': 9, '10': 'ID'},
    {'1': 'UserToken', '3': 2, '4': 1, '5': 9, '10': 'UserToken'},
    {
      '1': 'Request',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.McpAskQuestionRequest',
      '10': 'Request'
    },
    {'1': 'Timestamp', '3': 4, '4': 1, '5': 3, '10': 'Timestamp'},
    {'1': 'SessionId', '3': 5, '4': 1, '5': 9, '10': 'SessionId'},
    {'1': 'ExpiresAt', '3': 6, '4': 1, '5': 3, '10': 'ExpiresAt'},
  ],
};

/// Descriptor for `AskQuestionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List askQuestionRequestDescriptor = $convert.base64Decode(
    'ChJBc2tRdWVzdGlvblJlcXVlc3QSDgoCSUQYASABKAlSAklEEhwKCVVzZXJUb2tlbhgCIAEoCV'
    'IJVXNlclRva2VuEkEKB1JlcXVlc3QYAyABKAsyJy5hZ2VudGFzc2lzdHByb3RvLk1jcEFza1F1'
    'ZXN0aW9uUmVxdWVzdFIHUmVxdWVzdBIcCglUaW1lc3RhbXAYBCABKANSCVRpbWVzdGFtcBIcCg'
    'lTZXNzaW9uSWQYBSABKAlSCVNlc3Npb25JZBIcCglFeHBpcmVzQXQYBiABKANSCUV4cGlyZXNB'
    'dA==');

@$core.Deprecated('Use askQuestionResponseDescriptor instead')
const AskQuestionResponse$json = {
  '1': 'AskQuestionResponse',
  '2': [
    {'1': 'ID', '3': 1, '4': 1, '5': 9, '10': 'ID'},
    {'1': 'IsError', '3': 2, '4': 1, '5': 8, '10': 'IsError'},
    {
      '1': 'Meta',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.AskQuestionResponse.MetaEntry',
      '10': 'Meta'
    },
    {
      '1': 'contents',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.McpResultContent',
      '10': 'contents'
    },
  ],
  '3': [AskQuestionResponse_MetaEntry$json],
};

@$core.Deprecated('Use askQuestionResponseDescriptor instead')
const AskQuestionResponse_MetaEntry$json = {
  '1': 'MetaEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `AskQuestionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List askQuestionResponseDescriptor = $convert.base64Decode(
    'ChNBc2tRdWVzdGlvblJlc3BvbnNlEg4KAklEGAEgASgJUgJJRBIYCgdJc0Vycm9yGAIgASgIUg'
    'dJc0Vycm9yEkMKBE1ldGEYAyADKAsyLy5hZ2VudGFzc2lzdHByb3RvLkFza1F1ZXN0aW9uUmVz'
    'cG9uc2UuTWV0YUVudHJ5UgRNZXRhEj4KCGNvbnRlbnRzGAQgAygLMiIuYWdlbnRhc3Npc3Rwcm'
    '90by5NY3BSZXN1bHRDb250ZW50Ughjb250ZW50cxo3CglNZXRhRW50cnkSEAoDa2V5GAEgASgJ'
    'UgNrZXkSFAoFdmFsdWUYAiABKAlSBXZhbHVlOgI4AQ==');

@$core.Deprecated('Use mcpWorkReportRequestDescriptor instead')
const McpWorkReportRequest$json = {
  '1': 'McpWorkReportRequest',
  '2': [
    {'1': 'ProjectDirectory', '3': 1, '4': 1, '5': 9, '10': 'ProjectDirectory'},
    {'1': 'Summary', '3': 2, '4': 1, '5': 9, '10': 'Summary'},
    {'1': 'Timeout', '3': 3, '4': 1, '5': 5, '10': 'Timeout'},
    {'1': 'AgentName', '3': 4, '4': 1, '5': 9, '10': 'AgentName'},
    {
      '1': 'ReasoningModelName',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'ReasoningModelName'
    },
    {'1': 'McpClientName', '3': 6, '4': 1, '5': 9, '10': 'McpClientName'},
  ],
};

/// Descriptor for `McpWorkReportRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpWorkReportRequestDescriptor = $convert.base64Decode(
    'ChRNY3BXb3JrUmVwb3J0UmVxdWVzdBIqChBQcm9qZWN0RGlyZWN0b3J5GAEgASgJUhBQcm9qZW'
    'N0RGlyZWN0b3J5EhgKB1N1bW1hcnkYAiABKAlSB1N1bW1hcnkSGAoHVGltZW91dBgDIAEoBVIH'
    'VGltZW91dBIcCglBZ2VudE5hbWUYBCABKAlSCUFnZW50TmFtZRIuChJSZWFzb25pbmdNb2RlbE'
    '5hbWUYBSABKAlSElJlYXNvbmluZ01vZGVsTmFtZRIkCg1NY3BDbGllbnROYW1lGAYgASgJUg1N'
    'Y3BDbGllbnROYW1l');

@$core.Deprecated('Use workReportRequestDescriptor instead')
const WorkReportRequest$json = {
  '1': 'WorkReportRequest',
  '2': [
    {'1': 'ID', '3': 1, '4': 1, '5': 9, '10': 'ID'},
    {'1': 'UserToken', '3': 2, '4': 1, '5': 9, '10': 'UserToken'},
    {
      '1': 'Request',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.McpWorkReportRequest',
      '10': 'Request'
    },
    {'1': 'Timestamp', '3': 4, '4': 1, '5': 3, '10': 'Timestamp'},
    {'1': 'SessionId', '3': 5, '4': 1, '5': 9, '10': 'SessionId'},
    {'1': 'ExpiresAt', '3': 6, '4': 1, '5': 3, '10': 'ExpiresAt'},
  ],
};

/// Descriptor for `WorkReportRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workReportRequestDescriptor = $convert.base64Decode(
    'ChFXb3JrUmVwb3J0UmVxdWVzdBIOCgJJRBgBIAEoCVICSUQSHAoJVXNlclRva2VuGAIgASgJUg'
    'lVc2VyVG9rZW4SQAoHUmVxdWVzdBgDIAEoCzImLmFnZW50YXNzaXN0cHJvdG8uTWNwV29ya1Jl'
    'cG9ydFJlcXVlc3RSB1JlcXVlc3QSHAoJVGltZXN0YW1wGAQgASgDUglUaW1lc3RhbXASHAoJU2'
    'Vzc2lvbklkGAUgASgJUglTZXNzaW9uSWQSHAoJRXhwaXJlc0F0GAYgASgDUglFeHBpcmVzQXQ=');

@$core.Deprecated('Use workReportResponseDescriptor instead')
const WorkReportResponse$json = {
  '1': 'WorkReportResponse',
  '2': [
    {'1': 'ID', '3': 1, '4': 1, '5': 9, '10': 'ID'},
    {'1': 'IsError', '3': 2, '4': 1, '5': 8, '10': 'IsError'},
    {
      '1': 'Meta',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.WorkReportResponse.MetaEntry',
      '10': 'Meta'
    },
    {
      '1': 'contents',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.McpResultContent',
      '10': 'contents'
    },
  ],
  '3': [WorkReportResponse_MetaEntry$json],
};

@$core.Deprecated('Use workReportResponseDescriptor instead')
const WorkReportResponse_MetaEntry$json = {
  '1': 'MetaEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `WorkReportResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List workReportResponseDescriptor = $convert.base64Decode(
    'ChJXb3JrUmVwb3J0UmVzcG9uc2USDgoCSUQYASABKAlSAklEEhgKB0lzRXJyb3IYAiABKAhSB0'
    'lzRXJyb3ISQgoETWV0YRgDIAMoCzIuLmFnZW50YXNzaXN0cHJvdG8uV29ya1JlcG9ydFJlc3Bv'
    'bnNlLk1ldGFFbnRyeVIETWV0YRI+Cghjb250ZW50cxgEIAMoCzIiLmFnZW50YXNzaXN0cHJvdG'
    '8uTWNwUmVzdWx0Q29udGVudFIIY29udGVudHMaNwoJTWV0YUVudHJ5EhAKA2tleRgBIAEoCVID'
    'a2V5EhQKBXZhbHVlGAIgASgJUgV2YWx1ZToCOAE=');

@$core.Deprecated('Use mcpClientInfoDataDescriptor instead')
const McpClientInfoData$json = {
  '1': 'McpClientInfoData',
  '2': [
    {'1': 'ProtocolVersion', '3': 1, '4': 1, '5': 9, '10': 'ProtocolVersion'},
    {'1': 'CapabilitiesJson', '3': 2, '4': 1, '5': 9, '10': 'CapabilitiesJson'},
    {'1': 'ClientName', '3': 3, '4': 1, '5': 9, '10': 'ClientName'},
    {'1': 'ClientVersion', '3': 4, '4': 1, '5': 9, '10': 'ClientVersion'},
  ],
};

/// Descriptor for `McpClientInfoData`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpClientInfoDataDescriptor = $convert.base64Decode(
    'ChFNY3BDbGllbnRJbmZvRGF0YRIoCg9Qcm90b2NvbFZlcnNpb24YASABKAlSD1Byb3RvY29sVm'
    'Vyc2lvbhIqChBDYXBhYmlsaXRpZXNKc29uGAIgASgJUhBDYXBhYmlsaXRpZXNKc29uEh4KCkNs'
    'aWVudE5hbWUYAyABKAlSCkNsaWVudE5hbWUSJAoNQ2xpZW50VmVyc2lvbhgEIAEoCVINQ2xpZW'
    '50VmVyc2lvbg==');

@$core.Deprecated('Use mcpClientInfoRequestDescriptor instead')
const McpClientInfoRequest$json = {
  '1': 'McpClientInfoRequest',
  '2': [
    {'1': 'ID', '3': 1, '4': 1, '5': 9, '10': 'ID'},
    {'1': 'UserToken', '3': 2, '4': 1, '5': 9, '10': 'UserToken'},
    {
      '1': 'Request',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.McpClientInfoData',
      '10': 'Request'
    },
    {'1': 'Timestamp', '3': 4, '4': 1, '5': 3, '10': 'Timestamp'},
  ],
};

/// Descriptor for `McpClientInfoRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpClientInfoRequestDescriptor = $convert.base64Decode(
    'ChRNY3BDbGllbnRJbmZvUmVxdWVzdBIOCgJJRBgBIAEoCVICSUQSHAoJVXNlclRva2VuGAIgAS'
    'gJUglVc2VyVG9rZW4SPQoHUmVxdWVzdBgDIAEoCzIjLmFnZW50YXNzaXN0cHJvdG8uTWNwQ2xp'
    'ZW50SW5mb0RhdGFSB1JlcXVlc3QSHAoJVGltZXN0YW1wGAQgASgDUglUaW1lc3RhbXA=');

@$core.Deprecated('Use mcpClientInfoResponseDescriptor instead')
const McpClientInfoResponse$json = {
  '1': 'McpClientInfoResponse',
  '2': [
    {'1': 'Success', '3': 1, '4': 1, '5': 8, '10': 'Success'},
  ],
};

/// Descriptor for `McpClientInfoResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpClientInfoResponseDescriptor =
    $convert.base64Decode(
        'ChVNY3BDbGllbnRJbmZvUmVzcG9uc2USGAoHU3VjY2VzcxgBIAEoCFIHU3VjY2Vzcw==');

@$core.Deprecated('Use checkMessageValidityRequestDescriptor instead')
const CheckMessageValidityRequest$json = {
  '1': 'CheckMessageValidityRequest',
  '2': [
    {'1': 'request_ids', '3': 1, '4': 3, '5': 9, '10': 'requestIds'},
  ],
};

/// Descriptor for `CheckMessageValidityRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkMessageValidityRequestDescriptor =
    $convert.base64Decode(
        'ChtDaGVja01lc3NhZ2VWYWxpZGl0eVJlcXVlc3QSHwoLcmVxdWVzdF9pZHMYASADKAlSCnJlcX'
        'Vlc3RJZHM=');

@$core.Deprecated('Use checkMessageValidityResponseDescriptor instead')
const CheckMessageValidityResponse$json = {
  '1': 'CheckMessageValidityResponse',
  '2': [
    {
      '1': 'validity',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.CheckMessageValidityResponse.ValidityEntry',
      '10': 'validity'
    },
  ],
  '3': [CheckMessageValidityResponse_ValidityEntry$json],
};

@$core.Deprecated('Use checkMessageValidityResponseDescriptor instead')
const CheckMessageValidityResponse_ValidityEntry$json = {
  '1': 'ValidityEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 8, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `CheckMessageValidityResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List checkMessageValidityResponseDescriptor = $convert.base64Decode(
    'ChxDaGVja01lc3NhZ2VWYWxpZGl0eVJlc3BvbnNlElgKCHZhbGlkaXR5GAEgAygLMjwuYWdlbn'
    'Rhc3Npc3Rwcm90by5DaGVja01lc3NhZ2VWYWxpZGl0eVJlc3BvbnNlLlZhbGlkaXR5RW50cnlS'
    'CHZhbGlkaXR5GjsKDVZhbGlkaXR5RW50cnkSEAoDa2V5GAEgASgJUgNrZXkSFAoFdmFsdWUYAi'
    'ABKAhSBXZhbHVlOgI4AQ==');

@$core.Deprecated('Use getPendingMessagesRequestDescriptor instead')
const GetPendingMessagesRequest$json = {
  '1': 'GetPendingMessagesRequest',
  '2': [
    {'1': 'user_token', '3': 1, '4': 1, '5': 9, '10': 'userToken'},
  ],
};

/// Descriptor for `GetPendingMessagesRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getPendingMessagesRequestDescriptor =
    $convert.base64Decode(
        'ChlHZXRQZW5kaW5nTWVzc2FnZXNSZXF1ZXN0Eh0KCnVzZXJfdG9rZW4YASABKAlSCXVzZXJUb2'
        'tlbg==');

@$core.Deprecated('Use pendingMessageDescriptor instead')
const PendingMessage$json = {
  '1': 'PendingMessage',
  '2': [
    {'1': 'message_type', '3': 1, '4': 1, '5': 9, '10': 'messageType'},
    {
      '1': 'ask_question_request',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.AskQuestionRequest',
      '10': 'askQuestionRequest'
    },
    {
      '1': 'work_report_request',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.WorkReportRequest',
      '10': 'workReportRequest'
    },
    {'1': 'created_at', '3': 4, '4': 1, '5': 3, '10': 'createdAt'},
    {'1': 'timeout', '3': 5, '4': 1, '5': 5, '10': 'timeout'},
    {'1': 'expires_at', '3': 6, '4': 1, '5': 3, '10': 'expiresAt'},
  ],
};

/// Descriptor for `PendingMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List pendingMessageDescriptor = $convert.base64Decode(
    'Cg5QZW5kaW5nTWVzc2FnZRIhCgxtZXNzYWdlX3R5cGUYASABKAlSC21lc3NhZ2VUeXBlElYKFG'
    'Fza19xdWVzdGlvbl9yZXF1ZXN0GAIgASgLMiQuYWdlbnRhc3Npc3Rwcm90by5Bc2tRdWVzdGlv'
    'blJlcXVlc3RSEmFza1F1ZXN0aW9uUmVxdWVzdBJTChN3b3JrX3JlcG9ydF9yZXF1ZXN0GAMgAS'
    'gLMiMuYWdlbnRhc3Npc3Rwcm90by5Xb3JrUmVwb3J0UmVxdWVzdFIRd29ya1JlcG9ydFJlcXVl'
    'c3QSHQoKY3JlYXRlZF9hdBgEIAEoA1IJY3JlYXRlZEF0EhgKB3RpbWVvdXQYBSABKAVSB3RpbW'
    'VvdXQSHQoKZXhwaXJlc19hdBgGIAEoA1IJZXhwaXJlc0F0');

@$core.Deprecated('Use getPendingMessagesResponseDescriptor instead')
const GetPendingMessagesResponse$json = {
  '1': 'GetPendingMessagesResponse',
  '2': [
    {
      '1': 'pending_messages',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.PendingMessage',
      '10': 'pendingMessages'
    },
    {'1': 'total_count', '3': 2, '4': 1, '5': 5, '10': 'totalCount'},
  ],
};

/// Descriptor for `GetPendingMessagesResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getPendingMessagesResponseDescriptor =
    $convert.base64Decode(
        'ChpHZXRQZW5kaW5nTWVzc2FnZXNSZXNwb25zZRJLChBwZW5kaW5nX21lc3NhZ2VzGAEgAygLMi'
        'AuYWdlbnRhc3Npc3Rwcm90by5QZW5kaW5nTWVzc2FnZVIPcGVuZGluZ01lc3NhZ2VzEh8KC3Rv'
        'dGFsX2NvdW50GAIgASgFUgp0b3RhbENvdW50');

@$core.Deprecated('Use requestCancelledNotificationDescriptor instead')
const RequestCancelledNotification$json = {
  '1': 'RequestCancelledNotification',
  '2': [
    {'1': 'request_id', '3': 1, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'message_type', '3': 3, '4': 1, '5': 9, '10': 'messageType'},
    {'1': 'reason_code', '3': 4, '4': 1, '5': 9, '10': 'reasonCode'},
  ],
};

/// Descriptor for `RequestCancelledNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestCancelledNotificationDescriptor =
    $convert.base64Decode(
        'ChxSZXF1ZXN0Q2FuY2VsbGVkTm90aWZpY2F0aW9uEh0KCnJlcXVlc3RfaWQYASABKAlSCXJlcX'
        'Vlc3RJZBIWCgZyZWFzb24YAiABKAlSBnJlYXNvbhIhCgxtZXNzYWdlX3R5cGUYAyABKAlSC21l'
        'c3NhZ2VUeXBlEh8KC3JlYXNvbl9jb2RlGAQgASgJUgpyZWFzb25Db2Rl');

@$core.Deprecated('Use mcpHeartbeatRequestDescriptor instead')
const McpHeartbeatRequest$json = {
  '1': 'McpHeartbeatRequest',
  '2': [
    {'1': 'SessionId', '3': 1, '4': 1, '5': 9, '10': 'SessionId'},
    {'1': 'UserToken', '3': 2, '4': 1, '5': 9, '10': 'UserToken'},
    {'1': 'Timestamp', '3': 3, '4': 1, '5': 3, '10': 'Timestamp'},
  ],
};

/// Descriptor for `McpHeartbeatRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpHeartbeatRequestDescriptor = $convert.base64Decode(
    'ChNNY3BIZWFydGJlYXRSZXF1ZXN0EhwKCVNlc3Npb25JZBgBIAEoCVIJU2Vzc2lvbklkEhwKCV'
    'VzZXJUb2tlbhgCIAEoCVIJVXNlclRva2VuEhwKCVRpbWVzdGFtcBgDIAEoA1IJVGltZXN0YW1w');

@$core.Deprecated('Use mcpHeartbeatResponseDescriptor instead')
const McpHeartbeatResponse$json = {
  '1': 'McpHeartbeatResponse',
  '2': [
    {'1': 'Success', '3': 1, '4': 1, '5': 8, '10': 'Success'},
  ],
};

/// Descriptor for `McpHeartbeatResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List mcpHeartbeatResponseDescriptor =
    $convert.base64Decode(
        'ChRNY3BIZWFydGJlYXRSZXNwb25zZRIYCgdTdWNjZXNzGAEgASgIUgdTdWNjZXNz');

@$core.Deprecated('Use resetTimeoutRequestDescriptor instead')
const ResetTimeoutRequest$json = {
  '1': 'ResetTimeoutRequest',
  '2': [
    {'1': 'RequestId', '3': 1, '4': 1, '5': 9, '10': 'RequestId'},
    {'1': 'extend_by_seconds', '3': 2, '4': 1, '5': 5, '10': 'extendBySeconds'},
  ],
};

/// Descriptor for `ResetTimeoutRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resetTimeoutRequestDescriptor = $convert.base64Decode(
    'ChNSZXNldFRpbWVvdXRSZXF1ZXN0EhwKCVJlcXVlc3RJZBgBIAEoCVIJUmVxdWVzdElkEioKEW'
    'V4dGVuZF9ieV9zZWNvbmRzGAIgASgFUg9leHRlbmRCeVNlY29uZHM=');

@$core.Deprecated('Use resetTimeoutResponseDescriptor instead')
const ResetTimeoutResponse$json = {
  '1': 'ResetTimeoutResponse',
  '2': [
    {'1': 'RequestId', '3': 1, '4': 1, '5': 9, '10': 'RequestId'},
    {'1': 'Success', '3': 2, '4': 1, '5': 8, '10': 'Success'},
  ],
};

/// Descriptor for `ResetTimeoutResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List resetTimeoutResponseDescriptor = $convert.base64Decode(
    'ChRSZXNldFRpbWVvdXRSZXNwb25zZRIcCglSZXF1ZXN0SWQYASABKAlSCVJlcXVlc3RJZBIYCg'
    'dTdWNjZXNzGAIgASgIUgdTdWNjZXNz');

@$core.Deprecated('Use requestTimeoutUpdatedNotificationDescriptor instead')
const RequestTimeoutUpdatedNotification$json = {
  '1': 'RequestTimeoutUpdatedNotification',
  '2': [
    {'1': 'request_id', '3': 1, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'message_type', '3': 2, '4': 1, '5': 9, '10': 'messageType'},
    {'1': 'expires_at', '3': 3, '4': 1, '5': 3, '10': 'expiresAt'},
    {
      '1': 'absolute_expires_at',
      '3': 4,
      '4': 1,
      '5': 3,
      '10': 'absoluteExpiresAt'
    },
    {
      '1': 'inactivity_timeout',
      '3': 5,
      '4': 1,
      '5': 5,
      '10': 'inactivityTimeout'
    },
    {
      '1': 'last_extension_seconds',
      '3': 6,
      '4': 1,
      '5': 5,
      '10': 'lastExtensionSeconds'
    },
    {'1': 'manual_extension', '3': 7, '4': 1, '5': 8, '10': 'manualExtension'},
  ],
};

/// Descriptor for `RequestTimeoutUpdatedNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestTimeoutUpdatedNotificationDescriptor = $convert.base64Decode(
    'CiFSZXF1ZXN0VGltZW91dFVwZGF0ZWROb3RpZmljYXRpb24SHQoKcmVxdWVzdF9pZBgBIAEoCV'
    'IJcmVxdWVzdElkEiEKDG1lc3NhZ2VfdHlwZRgCIAEoCVILbWVzc2FnZVR5cGUSHQoKZXhwaXJl'
    'c19hdBgDIAEoA1IJZXhwaXJlc0F0Ei4KE2Fic29sdXRlX2V4cGlyZXNfYXQYBCABKANSEWFic2'
    '9sdXRlRXhwaXJlc0F0Ei0KEmluYWN0aXZpdHlfdGltZW91dBgFIAEoBVIRaW5hY3Rpdml0eVRp'
    'bWVvdXQSNAoWbGFzdF9leHRlbnNpb25fc2Vjb25kcxgGIAEoBVIUbGFzdEV4dGVuc2lvblNlY2'
    '9uZHMSKQoQbWFudWFsX2V4dGVuc2lvbhgHIAEoCFIPbWFudWFsRXh0ZW5zaW9u');

@$core.Deprecated('Use requestStatusRequestDescriptor instead')
const RequestStatusRequest$json = {
  '1': 'RequestStatusRequest',
  '2': [
    {'1': 'RequestId', '3': 1, '4': 1, '5': 9, '10': 'RequestId'},
  ],
};

/// Descriptor for `RequestStatusRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestStatusRequestDescriptor = $convert.base64Decode(
    'ChRSZXF1ZXN0U3RhdHVzUmVxdWVzdBIcCglSZXF1ZXN0SWQYASABKAlSCVJlcXVlc3RJZA==');

@$core.Deprecated('Use requestStatusResponseDescriptor instead')
const RequestStatusResponse$json = {
  '1': 'RequestStatusResponse',
  '2': [
    {'1': 'RequestId', '3': 1, '4': 1, '5': 9, '10': 'RequestId'},
    {'1': 'Pending', '3': 2, '4': 1, '5': 8, '10': 'Pending'},
  ],
};

/// Descriptor for `RequestStatusResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List requestStatusResponseDescriptor = $convert.base64Decode(
    'ChVSZXF1ZXN0U3RhdHVzUmVzcG9uc2USHAoJUmVxdWVzdElkGAEgASgJUglSZXF1ZXN0SWQSGA'
    'oHUGVuZGluZxgCIAEoCFIHUGVuZGluZw==');

@$core.Deprecated('Use onlineUserDescriptor instead')
const OnlineUser$json = {
  '1': 'OnlineUser',
  '2': [
    {'1': 'client_id', '3': 1, '4': 1, '5': 9, '10': 'clientId'},
    {'1': 'nickname', '3': 2, '4': 1, '5': 9, '10': 'nickname'},
    {'1': 'connected_at', '3': 3, '4': 1, '5': 3, '10': 'connectedAt'},
  ],
};

/// Descriptor for `OnlineUser`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List onlineUserDescriptor = $convert.base64Decode(
    'CgpPbmxpbmVVc2VyEhsKCWNsaWVudF9pZBgBIAEoCVIIY2xpZW50SWQSGgoIbmlja25hbWUYAi'
    'ABKAlSCG5pY2tuYW1lEiEKDGNvbm5lY3RlZF9hdBgDIAEoA1ILY29ubmVjdGVkQXQ=');

@$core.Deprecated('Use getOnlineUsersRequestDescriptor instead')
const GetOnlineUsersRequest$json = {
  '1': 'GetOnlineUsersRequest',
  '2': [
    {'1': 'user_token', '3': 1, '4': 1, '5': 9, '10': 'userToken'},
  ],
};

/// Descriptor for `GetOnlineUsersRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getOnlineUsersRequestDescriptor = $convert.base64Decode(
    'ChVHZXRPbmxpbmVVc2Vyc1JlcXVlc3QSHQoKdXNlcl90b2tlbhgBIAEoCVIJdXNlclRva2Vu');

@$core.Deprecated('Use getOnlineUsersResponseDescriptor instead')
const GetOnlineUsersResponse$json = {
  '1': 'GetOnlineUsersResponse',
  '2': [
    {
      '1': 'online_users',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.OnlineUser',
      '10': 'onlineUsers'
    },
    {'1': 'total_count', '3': 2, '4': 1, '5': 5, '10': 'totalCount'},
  ],
};

/// Descriptor for `GetOnlineUsersResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List getOnlineUsersResponseDescriptor = $convert.base64Decode(
    'ChZHZXRPbmxpbmVVc2Vyc1Jlc3BvbnNlEj8KDG9ubGluZV91c2VycxgBIAMoCzIcLmFnZW50YX'
    'NzaXN0cHJvdG8uT25saW5lVXNlclILb25saW5lVXNlcnMSHwoLdG90YWxfY291bnQYAiABKAVS'
    'CnRvdGFsQ291bnQ=');

@$core.Deprecated('Use chatMessageDescriptor instead')
const ChatMessage$json = {
  '1': 'ChatMessage',
  '2': [
    {'1': 'message_id', '3': 1, '4': 1, '5': 9, '10': 'messageId'},
    {'1': 'sender_client_id', '3': 2, '4': 1, '5': 9, '10': 'senderClientId'},
    {'1': 'sender_nickname', '3': 3, '4': 1, '5': 9, '10': 'senderNickname'},
    {
      '1': 'receiver_client_id',
      '3': 4,
      '4': 1,
      '5': 9,
      '10': 'receiverClientId'
    },
    {
      '1': 'receiver_nickname',
      '3': 5,
      '4': 1,
      '5': 9,
      '10': 'receiverNickname'
    },
    {'1': 'content', '3': 6, '4': 1, '5': 9, '10': 'content'},
    {'1': 'sent_at', '3': 7, '4': 1, '5': 3, '10': 'sentAt'},
    {
      '1': 'forward_target',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardTarget',
      '10': 'forwardTarget'
    },
  ],
};

/// Descriptor for `ChatMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatMessageDescriptor = $convert.base64Decode(
    'CgtDaGF0TWVzc2FnZRIdCgptZXNzYWdlX2lkGAEgASgJUgltZXNzYWdlSWQSKAoQc2VuZGVyX2'
    'NsaWVudF9pZBgCIAEoCVIOc2VuZGVyQ2xpZW50SWQSJwoPc2VuZGVyX25pY2tuYW1lGAMgASgJ'
    'Ug5zZW5kZXJOaWNrbmFtZRIsChJyZWNlaXZlcl9jbGllbnRfaWQYBCABKAlSEHJlY2VpdmVyQ2'
    'xpZW50SWQSKwoRcmVjZWl2ZXJfbmlja25hbWUYBSABKAlSEHJlY2VpdmVyTmlja25hbWUSGAoH'
    'Y29udGVudBgGIAEoCVIHY29udGVudBIXCgdzZW50X2F0GAcgASgDUgZzZW50QXQSRgoOZm9yd2'
    'FyZF90YXJnZXQYCCABKAsyHy5hZ2VudGFzc2lzdHByb3RvLkZvcndhcmRUYXJnZXRSDWZvcndh'
    'cmRUYXJnZXQ=');

@$core.Deprecated('Use forwardTargetDescriptor instead')
const ForwardTarget$json = {
  '1': 'ForwardTarget',
  '2': [
    {
      '1': 'mode',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.agentassistproto.ForwardTarget.Mode',
      '10': 'mode'
    },
    {'1': 'window_id', '3': 2, '4': 1, '5': 9, '10': 'windowId'},
  ],
  '4': [ForwardTarget_Mode$json],
};

@$core.Deprecated('Use forwardTargetDescriptor instead')
const ForwardTarget_Mode$json = {
  '1': 'Mode',
  '2': [
    {'1': 'MODE_UNSPECIFIED', '2': 0},
    {'1': 'FOCUSED_WINDOW', '2': 1},
    {'1': 'SPECIFIC_WINDOW', '2': 2},
  ],
};

/// Descriptor for `ForwardTarget`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardTargetDescriptor = $convert.base64Decode(
    'Cg1Gb3J3YXJkVGFyZ2V0EjgKBG1vZGUYASABKA4yJC5hZ2VudGFzc2lzdHByb3RvLkZvcndhcm'
    'RUYXJnZXQuTW9kZVIEbW9kZRIbCgl3aW5kb3dfaWQYAiABKAlSCHdpbmRvd0lkIkUKBE1vZGUS'
    'FAoQTU9ERV9VTlNQRUNJRklFRBAAEhIKDkZPQ1VTRURfV0lORE9XEAESEwoPU1BFQ0lGSUNfV0'
    'lORE9XEAI=');

@$core.Deprecated('Use forwardWindowItemDescriptor instead')
const ForwardWindowItem$json = {
  '1': 'ForwardWindowItem',
  '2': [
    {'1': 'window_id', '3': 1, '4': 1, '5': 9, '10': 'windowId'},
    {'1': 'title', '3': 2, '4': 1, '5': 9, '10': 'title'},
  ],
};

/// Descriptor for `ForwardWindowItem`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardWindowItemDescriptor = $convert.base64Decode(
    'ChFGb3J3YXJkV2luZG93SXRlbRIbCgl3aW5kb3dfaWQYASABKAlSCHdpbmRvd0lkEhQKBXRpdG'
    'xlGAIgASgJUgV0aXRsZQ==');

@$core.Deprecated('Use sendChatMessageRequestDescriptor instead')
const SendChatMessageRequest$json = {
  '1': 'SendChatMessageRequest',
  '2': [
    {
      '1': 'receiver_client_id',
      '3': 1,
      '4': 1,
      '5': 9,
      '10': 'receiverClientId'
    },
    {'1': 'content', '3': 2, '4': 1, '5': 9, '10': 'content'},
    {
      '1': 'forward_target',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardTarget',
      '10': 'forwardTarget'
    },
  ],
};

/// Descriptor for `SendChatMessageRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List sendChatMessageRequestDescriptor = $convert.base64Decode(
    'ChZTZW5kQ2hhdE1lc3NhZ2VSZXF1ZXN0EiwKEnJlY2VpdmVyX2NsaWVudF9pZBgBIAEoCVIQcm'
    'VjZWl2ZXJDbGllbnRJZBIYCgdjb250ZW50GAIgASgJUgdjb250ZW50EkYKDmZvcndhcmRfdGFy'
    'Z2V0GAMgASgLMh8uYWdlbnRhc3Npc3Rwcm90by5Gb3J3YXJkVGFyZ2V0Ug1mb3J3YXJkVGFyZ2'
    'V0');

@$core.Deprecated('Use chatMessageNotificationDescriptor instead')
const ChatMessageNotification$json = {
  '1': 'ChatMessageNotification',
  '2': [
    {
      '1': 'chat_message',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ChatMessage',
      '10': 'chatMessage'
    },
  ],
};

/// Descriptor for `ChatMessageNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List chatMessageNotificationDescriptor =
    $convert.base64Decode(
        'ChdDaGF0TWVzc2FnZU5vdGlmaWNhdGlvbhJACgxjaGF0X21lc3NhZ2UYASABKAsyHS5hZ2VudG'
        'Fzc2lzdHByb3RvLkNoYXRNZXNzYWdlUgtjaGF0TWVzc2FnZQ==');

@$core.Deprecated('Use forwardStateQueryRequestDescriptor instead')
const ForwardStateQueryRequest$json = {
  '1': 'ForwardStateQueryRequest',
  '2': [
    {'1': 'request_id', '3': 1, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'target_client_id', '3': 2, '4': 1, '5': 9, '10': 'targetClientId'},
    {
      '1': 'requester_client_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'requesterClientId'
    },
  ],
};

/// Descriptor for `ForwardStateQueryRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardStateQueryRequestDescriptor = $convert.base64Decode(
    'ChhGb3J3YXJkU3RhdGVRdWVyeVJlcXVlc3QSHQoKcmVxdWVzdF9pZBgBIAEoCVIJcmVxdWVzdE'
    'lkEigKEHRhcmdldF9jbGllbnRfaWQYAiABKAlSDnRhcmdldENsaWVudElkEi4KE3JlcXVlc3Rl'
    'cl9jbGllbnRfaWQYAyABKAlSEXJlcXVlc3RlckNsaWVudElk');

@$core.Deprecated('Use forwardStateQueryResponseDescriptor instead')
const ForwardStateQueryResponse$json = {
  '1': 'ForwardStateQueryResponse',
  '2': [
    {'1': 'request_id', '3': 1, '4': 1, '5': 9, '10': 'requestId'},
    {'1': 'target_client_id', '3': 2, '4': 1, '5': 9, '10': 'targetClientId'},
    {
      '1': 'responder_client_id',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'responderClientId'
    },
    {'1': 'forward_enabled', '3': 4, '4': 1, '5': 8, '10': 'forwardEnabled'},
    {
      '1': 'windows',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.ForwardWindowItem',
      '10': 'windows'
    },
  ],
};

/// Descriptor for `ForwardStateQueryResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardStateQueryResponseDescriptor = $convert.base64Decode(
    'ChlGb3J3YXJkU3RhdGVRdWVyeVJlc3BvbnNlEh0KCnJlcXVlc3RfaWQYASABKAlSCXJlcXVlc3'
    'RJZBIoChB0YXJnZXRfY2xpZW50X2lkGAIgASgJUg50YXJnZXRDbGllbnRJZBIuChNyZXNwb25k'
    'ZXJfY2xpZW50X2lkGAMgASgJUhFyZXNwb25kZXJDbGllbnRJZBInCg9mb3J3YXJkX2VuYWJsZW'
    'QYBCABKAhSDmZvcndhcmRFbmFibGVkEj0KB3dpbmRvd3MYBSADKAsyIy5hZ2VudGFzc2lzdHBy'
    'b3RvLkZvcndhcmRXaW5kb3dJdGVtUgd3aW5kb3dz');

@$core.Deprecated('Use forwardStateChangedNotificationDescriptor instead')
const ForwardStateChangedNotification$json = {
  '1': 'ForwardStateChangedNotification',
  '2': [
    {'1': 'source_client_id', '3': 1, '4': 1, '5': 9, '10': 'sourceClientId'},
    {'1': 'forward_enabled', '3': 2, '4': 1, '5': 8, '10': 'forwardEnabled'},
    {
      '1': 'windows',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.agentassistproto.ForwardWindowItem',
      '10': 'windows'
    },
  ],
};

/// Descriptor for `ForwardStateChangedNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardStateChangedNotificationDescriptor =
    $convert.base64Decode(
        'Ch9Gb3J3YXJkU3RhdGVDaGFuZ2VkTm90aWZpY2F0aW9uEigKEHNvdXJjZV9jbGllbnRfaWQYAS'
        'ABKAlSDnNvdXJjZUNsaWVudElkEicKD2ZvcndhcmRfZW5hYmxlZBgCIAEoCFIOZm9yd2FyZEVu'
        'YWJsZWQSPQoHd2luZG93cxgDIAMoCzIjLmFnZW50YXNzaXN0cHJvdG8uRm9yd2FyZFdpbmRvd0'
        'l0ZW1SB3dpbmRvd3M=');

@$core.Deprecated('Use forwardDeliveryErrorNotificationDescriptor instead')
const ForwardDeliveryErrorNotification$json = {
  '1': 'ForwardDeliveryErrorNotification',
  '2': [
    {'1': 'target_client_id', '3': 1, '4': 1, '5': 9, '10': 'targetClientId'},
    {'1': 'peer_client_id', '3': 2, '4': 1, '5': 9, '10': 'peerClientId'},
    {'1': 'invalid_window_id', '3': 3, '4': 1, '5': 9, '10': 'invalidWindowId'},
    {'1': 'reason', '3': 4, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `ForwardDeliveryErrorNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List forwardDeliveryErrorNotificationDescriptor =
    $convert.base64Decode(
        'CiBGb3J3YXJkRGVsaXZlcnlFcnJvck5vdGlmaWNhdGlvbhIoChB0YXJnZXRfY2xpZW50X2lkGA'
        'EgASgJUg50YXJnZXRDbGllbnRJZBIkCg5wZWVyX2NsaWVudF9pZBgCIAEoCVIMcGVlckNsaWVu'
        'dElkEioKEWludmFsaWRfd2luZG93X2lkGAMgASgJUg9pbnZhbGlkV2luZG93SWQSFgoGcmVhc2'
        '9uGAQgASgJUgZyZWFzb24=');

@$core.Deprecated('Use userLoginResponseDescriptor instead')
const UserLoginResponse$json = {
  '1': 'UserLoginResponse',
  '2': [
    {'1': 'client_id', '3': 1, '4': 1, '5': 9, '10': 'clientId'},
    {'1': 'success', '3': 2, '4': 1, '5': 8, '10': 'success'},
    {'1': 'error_message', '3': 3, '4': 1, '5': 9, '10': 'errorMessage'},
  ],
};

/// Descriptor for `UserLoginResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List userLoginResponseDescriptor = $convert.base64Decode(
    'ChFVc2VyTG9naW5SZXNwb25zZRIbCgljbGllbnRfaWQYASABKAlSCGNsaWVudElkEhgKB3N1Y2'
    'Nlc3MYAiABKAhSB3N1Y2Nlc3MSIwoNZXJyb3JfbWVzc2FnZRgDIAEoCVIMZXJyb3JNZXNzYWdl');

@$core.Deprecated('Use userConnectionStatusNotificationDescriptor instead')
const UserConnectionStatusNotification$json = {
  '1': 'UserConnectionStatusNotification',
  '2': [
    {
      '1': 'user',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.OnlineUser',
      '10': 'user'
    },
    {'1': 'status', '3': 2, '4': 1, '5': 9, '10': 'status'},
    {'1': 'timestamp', '3': 3, '4': 1, '5': 3, '10': 'timestamp'},
  ],
};

/// Descriptor for `UserConnectionStatusNotification`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List userConnectionStatusNotificationDescriptor =
    $convert.base64Decode(
        'CiBVc2VyQ29ubmVjdGlvblN0YXR1c05vdGlmaWNhdGlvbhIwCgR1c2VyGAEgASgLMhwuYWdlbn'
        'Rhc3Npc3Rwcm90by5PbmxpbmVVc2VyUgR1c2VyEhYKBnN0YXR1cxgCIAEoCVIGc3RhdHVzEhwK'
        'CXRpbWVzdGFtcBgDIAEoA1IJdGltZXN0YW1w');

@$core.Deprecated('Use websocketMessageDescriptor instead')
const WebsocketMessage$json = {
  '1': 'WebsocketMessage',
  '2': [
    {'1': 'Cmd', '3': 1, '4': 1, '5': 9, '10': 'Cmd'},
    {
      '1': 'AskQuestionRequest',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.AskQuestionRequest',
      '10': 'AskQuestionRequest'
    },
    {
      '1': 'WorkReportRequest',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.WorkReportRequest',
      '10': 'WorkReportRequest'
    },
    {
      '1': 'AskQuestionResponse',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.AskQuestionResponse',
      '10': 'AskQuestionResponse'
    },
    {
      '1': 'WorkReportResponse',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.WorkReportResponse',
      '10': 'WorkReportResponse'
    },
    {
      '1': 'CheckMessageValidityRequest',
      '3': 13,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.CheckMessageValidityRequest',
      '10': 'CheckMessageValidityRequest'
    },
    {
      '1': 'CheckMessageValidityResponse',
      '3': 14,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.CheckMessageValidityResponse',
      '10': 'CheckMessageValidityResponse'
    },
    {
      '1': 'GetPendingMessagesRequest',
      '3': 15,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.GetPendingMessagesRequest',
      '10': 'GetPendingMessagesRequest'
    },
    {
      '1': 'GetPendingMessagesResponse',
      '3': 16,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.GetPendingMessagesResponse',
      '10': 'GetPendingMessagesResponse'
    },
    {
      '1': 'RequestCancelledNotification',
      '3': 17,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.RequestCancelledNotification',
      '10': 'RequestCancelledNotification'
    },
    {
      '1': 'GetOnlineUsersRequest',
      '3': 19,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.GetOnlineUsersRequest',
      '10': 'GetOnlineUsersRequest'
    },
    {
      '1': 'GetOnlineUsersResponse',
      '3': 20,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.GetOnlineUsersResponse',
      '10': 'GetOnlineUsersResponse'
    },
    {
      '1': 'SendChatMessageRequest',
      '3': 21,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.SendChatMessageRequest',
      '10': 'SendChatMessageRequest'
    },
    {
      '1': 'ChatMessageNotification',
      '3': 22,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ChatMessageNotification',
      '10': 'ChatMessageNotification'
    },
    {
      '1': 'UserLoginResponse',
      '3': 23,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.UserLoginResponse',
      '10': 'UserLoginResponse'
    },
    {
      '1': 'UserConnectionStatusNotification',
      '3': 24,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.UserConnectionStatusNotification',
      '10': 'UserConnectionStatusNotification'
    },
    {
      '1': 'ForwardStateQueryRequest',
      '3': 25,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardStateQueryRequest',
      '10': 'ForwardStateQueryRequest'
    },
    {
      '1': 'ForwardStateQueryResponse',
      '3': 26,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardStateQueryResponse',
      '10': 'ForwardStateQueryResponse'
    },
    {
      '1': 'ForwardStateChangedNotification',
      '3': 27,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardStateChangedNotification',
      '10': 'ForwardStateChangedNotification'
    },
    {
      '1': 'ForwardDeliveryErrorNotification',
      '3': 28,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ForwardDeliveryErrorNotification',
      '10': 'ForwardDeliveryErrorNotification'
    },
    {
      '1': 'ResetTimeoutRequest',
      '3': 29,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ResetTimeoutRequest',
      '10': 'ResetTimeoutRequest'
    },
    {
      '1': 'ResetTimeoutResponse',
      '3': 30,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.ResetTimeoutResponse',
      '10': 'ResetTimeoutResponse'
    },
    {
      '1': 'RequestTimeoutUpdatedNotification',
      '3': 31,
      '4': 1,
      '5': 11,
      '6': '.agentassistproto.RequestTimeoutUpdatedNotification',
      '10': 'RequestTimeoutUpdatedNotification'
    },
    {'1': 'StrParam', '3': 12, '4': 1, '5': 9, '10': 'StrParam'},
    {'1': 'Nickname', '3': 18, '4': 1, '5': 9, '10': 'Nickname'},
  ],
};

/// Descriptor for `WebsocketMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List websocketMessageDescriptor = $convert.base64Decode(
    'ChBXZWJzb2NrZXRNZXNzYWdlEhAKA0NtZBgBIAEoCVIDQ21kElQKEkFza1F1ZXN0aW9uUmVxdW'
    'VzdBgCIAEoCzIkLmFnZW50YXNzaXN0cHJvdG8uQXNrUXVlc3Rpb25SZXF1ZXN0UhJBc2tRdWVz'
    'dGlvblJlcXVlc3QSUQoRV29ya1JlcG9ydFJlcXVlc3QYAyABKAsyIy5hZ2VudGFzc2lzdHByb3'
    'RvLldvcmtSZXBvcnRSZXF1ZXN0UhFXb3JrUmVwb3J0UmVxdWVzdBJXChNBc2tRdWVzdGlvblJl'
    'c3BvbnNlGAQgASgLMiUuYWdlbnRhc3Npc3Rwcm90by5Bc2tRdWVzdGlvblJlc3BvbnNlUhNBc2'
    'tRdWVzdGlvblJlc3BvbnNlElQKEldvcmtSZXBvcnRSZXNwb25zZRgFIAEoCzIkLmFnZW50YXNz'
    'aXN0cHJvdG8uV29ya1JlcG9ydFJlc3BvbnNlUhJXb3JrUmVwb3J0UmVzcG9uc2USbwobQ2hlY2'
    'tNZXNzYWdlVmFsaWRpdHlSZXF1ZXN0GA0gASgLMi0uYWdlbnRhc3Npc3Rwcm90by5DaGVja01l'
    'c3NhZ2VWYWxpZGl0eVJlcXVlc3RSG0NoZWNrTWVzc2FnZVZhbGlkaXR5UmVxdWVzdBJyChxDaG'
    'Vja01lc3NhZ2VWYWxpZGl0eVJlc3BvbnNlGA4gASgLMi4uYWdlbnRhc3Npc3Rwcm90by5DaGVj'
    'a01lc3NhZ2VWYWxpZGl0eVJlc3BvbnNlUhxDaGVja01lc3NhZ2VWYWxpZGl0eVJlc3BvbnNlEm'
    'kKGUdldFBlbmRpbmdNZXNzYWdlc1JlcXVlc3QYDyABKAsyKy5hZ2VudGFzc2lzdHByb3RvLkdl'
    'dFBlbmRpbmdNZXNzYWdlc1JlcXVlc3RSGUdldFBlbmRpbmdNZXNzYWdlc1JlcXVlc3QSbAoaR2'
    'V0UGVuZGluZ01lc3NhZ2VzUmVzcG9uc2UYECABKAsyLC5hZ2VudGFzc2lzdHByb3RvLkdldFBl'
    'bmRpbmdNZXNzYWdlc1Jlc3BvbnNlUhpHZXRQZW5kaW5nTWVzc2FnZXNSZXNwb25zZRJyChxSZX'
    'F1ZXN0Q2FuY2VsbGVkTm90aWZpY2F0aW9uGBEgASgLMi4uYWdlbnRhc3Npc3Rwcm90by5SZXF1'
    'ZXN0Q2FuY2VsbGVkTm90aWZpY2F0aW9uUhxSZXF1ZXN0Q2FuY2VsbGVkTm90aWZpY2F0aW9uEl'
    '0KFUdldE9ubGluZVVzZXJzUmVxdWVzdBgTIAEoCzInLmFnZW50YXNzaXN0cHJvdG8uR2V0T25s'
    'aW5lVXNlcnNSZXF1ZXN0UhVHZXRPbmxpbmVVc2Vyc1JlcXVlc3QSYAoWR2V0T25saW5lVXNlcn'
    'NSZXNwb25zZRgUIAEoCzIoLmFnZW50YXNzaXN0cHJvdG8uR2V0T25saW5lVXNlcnNSZXNwb25z'
    'ZVIWR2V0T25saW5lVXNlcnNSZXNwb25zZRJgChZTZW5kQ2hhdE1lc3NhZ2VSZXF1ZXN0GBUgAS'
    'gLMiguYWdlbnRhc3Npc3Rwcm90by5TZW5kQ2hhdE1lc3NhZ2VSZXF1ZXN0UhZTZW5kQ2hhdE1l'
    'c3NhZ2VSZXF1ZXN0EmMKF0NoYXRNZXNzYWdlTm90aWZpY2F0aW9uGBYgASgLMikuYWdlbnRhc3'
    'Npc3Rwcm90by5DaGF0TWVzc2FnZU5vdGlmaWNhdGlvblIXQ2hhdE1lc3NhZ2VOb3RpZmljYXRp'
    'b24SUQoRVXNlckxvZ2luUmVzcG9uc2UYFyABKAsyIy5hZ2VudGFzc2lzdHByb3RvLlVzZXJMb2'
    'dpblJlc3BvbnNlUhFVc2VyTG9naW5SZXNwb25zZRJ+CiBVc2VyQ29ubmVjdGlvblN0YXR1c05v'
    'dGlmaWNhdGlvbhgYIAEoCzIyLmFnZW50YXNzaXN0cHJvdG8uVXNlckNvbm5lY3Rpb25TdGF0dX'
    'NOb3RpZmljYXRpb25SIFVzZXJDb25uZWN0aW9uU3RhdHVzTm90aWZpY2F0aW9uEmYKGEZvcndh'
    'cmRTdGF0ZVF1ZXJ5UmVxdWVzdBgZIAEoCzIqLmFnZW50YXNzaXN0cHJvdG8uRm9yd2FyZFN0YX'
    'RlUXVlcnlSZXF1ZXN0UhhGb3J3YXJkU3RhdGVRdWVyeVJlcXVlc3QSaQoZRm9yd2FyZFN0YXRl'
    'UXVlcnlSZXNwb25zZRgaIAEoCzIrLmFnZW50YXNzaXN0cHJvdG8uRm9yd2FyZFN0YXRlUXVlcn'
    'lSZXNwb25zZVIZRm9yd2FyZFN0YXRlUXVlcnlSZXNwb25zZRJ7Ch9Gb3J3YXJkU3RhdGVDaGFu'
    'Z2VkTm90aWZpY2F0aW9uGBsgASgLMjEuYWdlbnRhc3Npc3Rwcm90by5Gb3J3YXJkU3RhdGVDaG'
    'FuZ2VkTm90aWZpY2F0aW9uUh9Gb3J3YXJkU3RhdGVDaGFuZ2VkTm90aWZpY2F0aW9uEn4KIEZv'
    'cndhcmREZWxpdmVyeUVycm9yTm90aWZpY2F0aW9uGBwgASgLMjIuYWdlbnRhc3Npc3Rwcm90by'
    '5Gb3J3YXJkRGVsaXZlcnlFcnJvck5vdGlmaWNhdGlvblIgRm9yd2FyZERlbGl2ZXJ5RXJyb3JO'
    'b3RpZmljYXRpb24SVwoTUmVzZXRUaW1lb3V0UmVxdWVzdBgdIAEoCzIlLmFnZW50YXNzaXN0cH'
    'JvdG8uUmVzZXRUaW1lb3V0UmVxdWVzdFITUmVzZXRUaW1lb3V0UmVxdWVzdBJaChRSZXNldFRp'
    'bWVvdXRSZXNwb25zZRgeIAEoCzImLmFnZW50YXNzaXN0cHJvdG8uUmVzZXRUaW1lb3V0UmVzcG'
    '9uc2VSFFJlc2V0VGltZW91dFJlc3BvbnNlEoEBCiFSZXF1ZXN0VGltZW91dFVwZGF0ZWROb3Rp'
    'ZmljYXRpb24YHyABKAsyMy5hZ2VudGFzc2lzdHByb3RvLlJlcXVlc3RUaW1lb3V0VXBkYXRlZE'
    '5vdGlmaWNhdGlvblIhUmVxdWVzdFRpbWVvdXRVcGRhdGVkTm90aWZpY2F0aW9uEhoKCFN0clBh'
    'cmFtGAwgASgJUghTdHJQYXJhbRIaCghOaWNrbmFtZRgSIAEoCVIITmlja25hbWU=');

const $core.Map<$core.String, $core.dynamic> SrvAgentAssistServiceBase$json = {
  '1': 'SrvAgentAssist',
  '2': [
    {
      '1': 'AskQuestion',
      '2': '.agentassistproto.AskQuestionRequest',
      '3': '.agentassistproto.AskQuestionResponse'
    },
    {
      '1': 'WorkReport',
      '2': '.agentassistproto.WorkReportRequest',
      '3': '.agentassistproto.WorkReportResponse'
    },
    {
      '1': 'SendMcpClientInfo',
      '2': '.agentassistproto.McpClientInfoRequest',
      '3': '.agentassistproto.McpClientInfoResponse'
    },
    {
      '1': 'Heartbeat',
      '2': '.agentassistproto.McpHeartbeatRequest',
      '3': '.agentassistproto.McpHeartbeatResponse'
    },
    {
      '1': 'GetRequestStatus',
      '2': '.agentassistproto.RequestStatusRequest',
      '3': '.agentassistproto.RequestStatusResponse'
    },
  ],
};

@$core.Deprecated('Use srvAgentAssistServiceDescriptor instead')
const $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
    SrvAgentAssistServiceBase$messageJson = {
  '.agentassistproto.AskQuestionRequest': AskQuestionRequest$json,
  '.agentassistproto.McpAskQuestionRequest': McpAskQuestionRequest$json,
  '.agentassistproto.Question': Question$json,
  '.agentassistproto.Option': Option$json,
  '.agentassistproto.AskQuestionResponse': AskQuestionResponse$json,
  '.agentassistproto.AskQuestionResponse.MetaEntry':
      AskQuestionResponse_MetaEntry$json,
  '.agentassistproto.McpResultContent': McpResultContent$json,
  '.agentassistproto.TextContent': TextContent$json,
  '.agentassistproto.ImageContent': ImageContent$json,
  '.agentassistproto.AudioContent': AudioContent$json,
  '.agentassistproto.EmbeddedResource': EmbeddedResource$json,
  '.agentassistproto.WorkReportRequest': WorkReportRequest$json,
  '.agentassistproto.McpWorkReportRequest': McpWorkReportRequest$json,
  '.agentassistproto.WorkReportResponse': WorkReportResponse$json,
  '.agentassistproto.WorkReportResponse.MetaEntry':
      WorkReportResponse_MetaEntry$json,
  '.agentassistproto.McpClientInfoRequest': McpClientInfoRequest$json,
  '.agentassistproto.McpClientInfoData': McpClientInfoData$json,
  '.agentassistproto.McpClientInfoResponse': McpClientInfoResponse$json,
  '.agentassistproto.McpHeartbeatRequest': McpHeartbeatRequest$json,
  '.agentassistproto.McpHeartbeatResponse': McpHeartbeatResponse$json,
  '.agentassistproto.RequestStatusRequest': RequestStatusRequest$json,
  '.agentassistproto.RequestStatusResponse': RequestStatusResponse$json,
};

/// Descriptor for `SrvAgentAssist`. Decode as a `google.protobuf.ServiceDescriptorProto`.
final $typed_data.Uint8List srvAgentAssistServiceDescriptor = $convert.base64Decode(
    'Cg5TcnZBZ2VudEFzc2lzdBJaCgtBc2tRdWVzdGlvbhIkLmFnZW50YXNzaXN0cHJvdG8uQXNrUX'
    'Vlc3Rpb25SZXF1ZXN0GiUuYWdlbnRhc3Npc3Rwcm90by5Bc2tRdWVzdGlvblJlc3BvbnNlElcK'
    'CldvcmtSZXBvcnQSIy5hZ2VudGFzc2lzdHByb3RvLldvcmtSZXBvcnRSZXF1ZXN0GiQuYWdlbn'
    'Rhc3Npc3Rwcm90by5Xb3JrUmVwb3J0UmVzcG9uc2USZAoRU2VuZE1jcENsaWVudEluZm8SJi5h'
    'Z2VudGFzc2lzdHByb3RvLk1jcENsaWVudEluZm9SZXF1ZXN0GicuYWdlbnRhc3Npc3Rwcm90by'
    '5NY3BDbGllbnRJbmZvUmVzcG9uc2USWgoJSGVhcnRiZWF0EiUuYWdlbnRhc3Npc3Rwcm90by5N'
    'Y3BIZWFydGJlYXRSZXF1ZXN0GiYuYWdlbnRhc3Npc3Rwcm90by5NY3BIZWFydGJlYXRSZXNwb2'
    '5zZRJjChBHZXRSZXF1ZXN0U3RhdHVzEiYuYWdlbnRhc3Npc3Rwcm90by5SZXF1ZXN0U3RhdHVz'
    'UmVxdWVzdBonLmFnZW50YXNzaXN0cHJvdG8uUmVxdWVzdFN0YXR1c1Jlc3BvbnNl');

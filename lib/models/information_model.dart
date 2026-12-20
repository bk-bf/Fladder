// ignore_for_file: constant_identifier_names

import 'package:fladder/jellyfin/jellyfin_open_api.swagger.dart';
import 'package:fladder/util/bitrate_formatting.dart';
import 'package:fladder/util/size_formatting.dart';

class InformationModel {
  final Map<String, dynamic> baseInformation;
  final List<Map<String, dynamic>> videoStreams;
  final List<Map<String, dynamic>> audioStreams;
  final List<Map<String, dynamic>> subStreams;
  InformationModel({
    required this.baseInformation,
    required this.videoStreams,
    required this.audioStreams,
    required this.subStreams,
  });

  static InformationModel? fromResponse(BaseItemDto? item) {
    if (item == null) return null;
    var videoStreams = item.mediaStreams?.where((element) => element.type == MediaStreamType.video).toList() ?? [];
    var audioStreams = item.mediaStreams?.where((element) => element.type == MediaStreamType.audio).toList() ?? [];
    var subStreams = item.mediaStreams?.where((element) => element.type == MediaStreamType.subtitle).toList() ?? [];
    return InformationModel(
      baseInformation: {
        "Title": item.name,
        "Container": item.container,
        "Path": item.path,
        "Size": item.mediaSources?.firstOrNull?.size.byteFormat,
      },
      videoStreams: videoStreams
          .map(
            (e) => {
              "Title": e.displayTitle,
              "Codec": e.codec,
              "Profile": e.profile,
              "Level": e.level,
              "Resolution": "${e.width}x${e.height}",
              "Aspect Ratio": e.aspectRatio,
              "Interlaced": e.isInterlaced,
              "FrameRate": e.realFrameRate,
              "Bitrate": e.bitRate.videoBitrateFormat,
              "Bit depth": e.bitDepth,
              "Video range": e.videoRange,
              "Video range type": e.videoRangeType,
              "Ref frames": e.refFrames,
            },
          )
          .toList(),
      audioStreams: audioStreams
          .map(
            (e) => {
              "Title": e.displayTitle,
              "Language": e.language,
              "Codec": e.codec,
              "Layout": e.channelLayout,
              "Bitrate": e.bitRate.audioBitrateFormat,
              "Sample Rate": "${e.sampleRate} Hz",
              "Default": e.isDefault,
              "Forced": e.isForced,
              "External": e.isExternal,
            },
          )
          .toList(),
      subStreams: subStreams
          .map(
            (e) => {
              "Title": e.displayTitle,
              "Language": e.language,
              "Codec": e.codec,
              "Profile": e.profile,
              "Default": e.isDefault,
              "Forced": e.isForced,
              "External": e.isExternal,
            },
          )
          .toList(),
    );
  }

  static InformationModel? fromEpisodes(BaseItemDto? parent, List<BaseItemDto> episodes) {
    if (parent == null) return null;
    final withFiles = episodes.where((e) => e.mediaSources?.isNotEmpty == true).toList();
    final totalSize = withFiles.fold<int>(0, (sum, e) => sum + (e.mediaSources?.firstOrNull?.size ?? 0));
    List<List<MediaStream>> streamsOf(MediaStreamType type) =>
        withFiles.map((e) => (e.mediaStreams ?? <MediaStream>[]).where((s) => s.type == type).toList()).toList();
    String? tally(Iterable<Object> values) {
      final counts = <String, int>{};
      for (final value in values) {
        counts.update(value.toString(), (n) => n + 1, ifAbsent: () => 1);
      }
      if (counts.isEmpty) return null;
      final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      return sorted.map((e) => "${e.key} ×${e.value}").join(", ");
    }

    Map<String, dynamic> summary(List<List<MediaStream>> perEpisode, Map<String, Object? Function(MediaStream)> fields) =>
        {
          for (final field in fields.entries)
            field.key: tally(perEpisode.expand((streams) => streams.map(field.value).whereType<Object>().toSet())),
        };

    final video = streamsOf(MediaStreamType.video);
    final audio = streamsOf(MediaStreamType.audio);
    final subs = streamsOf(MediaStreamType.subtitle);
    return InformationModel(
      baseInformation: {
        "Title": parent.name,
        "Path": parent.path,
        "Episodes": "${withFiles.length} with files of ${episodes.length}",
        "Size": totalSize.byteFormat,
        "Container": tally(withFiles.map((e) => e.container).whereType<String>()),
      },
      videoStreams: [
        if (video.any((e) => e.isNotEmpty))
          summary(video, {
            "Codec": (s) => s.codec,
            "Profile": (s) => s.profile,
            "Resolution": (s) => "${s.width}x${s.height}",
            "Video range type": (s) => s.videoRangeType?.value,
            "Bit depth": (s) => s.bitDepth,
          }),
      ],
      audioStreams: [
        if (audio.any((e) => e.isNotEmpty))
          summary(audio, {
            "Language": (s) => s.language,
            "Codec": (s) => s.codec,
            "Layout": (s) => s.channelLayout,
          }),
      ],
      subStreams: [
        if (subs.any((e) => e.isNotEmpty))
          summary(subs, {
            "Language": (s) => s.language,
            "Codec": (s) => s.codec,
            "External": (s) => s.isExternal,
          }),
      ],
    );
  }

  InformationModel copyWith({
    Map<String, dynamic>? baseInformation,
    List<Map<String, dynamic>>? videoStreams,
    List<Map<String, dynamic>>? audioStreams,
    List<Map<String, dynamic>>? subStreams,
  }) {
    return InformationModel(
      baseInformation: baseInformation ?? this.baseInformation,
      videoStreams: videoStreams ?? this.videoStreams,
      audioStreams: audioStreams ?? this.audioStreams,
      subStreams: subStreams ?? this.subStreams,
    );
  }

  static String mapToString(Map<String, dynamic> map) {
    return map.entries.map((e) => "${e.key}: ${e.value}").join("\n");
  }

  static String streamsToString(List<Map<String, dynamic>> streams) {
    return streams.map((e) => mapToString(e)).join("\n");
  }

  @override
  String toString() => "${mapToString(baseInformation)}\n\n"
      "${streamsToString(videoStreams)}\n\n"
      "${streamsToString(audioStreams)}\n\n"
      "${streamsToString(subStreams)}\n\n";
}

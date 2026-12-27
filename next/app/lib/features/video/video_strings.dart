/// The words of the videos of sets, in English and Simplified Chinese.
library;

import '../../app/strings.dart';

class VideoStrings {
  const VideoStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get video => _('Video', '视频');
  String get add => _('Record or choose one. It stays on this device.', '拍摄或选择一个，只保存在这台设备上。');
  String get addShort => _('Add video', '添加视频');
  String get camera => _('Record a video', '拍摄视频');
  String get gallery => _('Choose from your videos', '从相册选择');
  String get cameraDenied => _(
    'The camera is not allowed. You can change that in the settings of your phone.',
    '没有相机权限，可以在手机设置中更改。',
  );
  String get videosDenied => _(
    'Your videos are not allowed. You can change that in the settings of your phone.',
    '没有相册权限，可以在手机设置中更改。',
  );
  String get cannotAdd => _('This video cannot be played here', '无法在这里播放这个视频');
  String get gone => _('The file of this video is gone', '这个视频的文件已不存在');
  String get goneBody => _('You can delete it here and add another one.', '可以在这里删除，然后添加另一个。');
  String get play => _('Play', '播放');
  String get pause => _('Pause', '暂停');
  String get frameBack => _('One picture back', '上一帧');
  String get frameOn => _('One picture on', '下一帧');
  String get place => _('Place in the video', '视频位置');
  String get startHere => _('Start here', '从这里开始');
  String get endHere => _('End here', '到这里结束');
  String get whole => _('Whole video', '完整视频');
  String get share => _('Give a copy away', '分享副本');
  String get shareTitle => _('Give this video away?', '分享这个视频？');
  String get shareBody => _(
    'It is the original: everything in the picture and the sound goes with it, also what you '
        'left out at the start and the end.',
    '分享的是原始视频，包含全部画面和声音，也包括开头和结尾没有选中的部分。',
  );
  String get shareYes => _('Share', '分享');
  String get delete => _('Delete video', '删除视频');
  String get deleteTitle => _('Delete this video?', '删除这个视频？');
  String get deleteBody =>
      _('It is only on this device and cannot come back.', '它只在这台设备上，删除后无法恢复。');
  String get deleteYes => _('Delete', '删除');
  String get options => _('Options', '选项');
}

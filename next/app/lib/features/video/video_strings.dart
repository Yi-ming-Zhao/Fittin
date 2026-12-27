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
  String get speed => _('Speed', '速度');
  String get place => _('Place in the video', '视频位置');
  String get startHere => _('Start here', '从这里开始');
  String get endHere => _('End here', '到这里结束');
  String get whole => _('Whole video', '完整视频');
  String get share => _('Share a copy', '分享副本');
  String get shareTitle => _('Share this video?', '分享这个视频？');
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

  // At a moment of the video.
  String get note => _('Note', '备注');
  String get draw => _('Draw', '画线');
  String get compare => _('Compare', '对照');
  String get part => _('Trim', '截取');
  String noteAt(String place) => _('At $place', '$place 处');
  String get noteHint => _('What do you see here?', '这一刻你看到了什么？');
  String get noteSave => _('Save note', '保存备注');
  String get write => _('Add words', '添加文字');
  String get changeText => _('Change the words', '修改文字');
  String get changeDrawing => _('Change the drawing', '修改画线');
  String get deleteNote => _('Delete this note', '删除这条备注');
  String get drawHint =>
      _('Tap two points for a line, or three for an angle.', '点两个点画一条线，点三个点量一个角度。');
  String get moveHint => _('Drag a point to move it.', '拖动圆点可以移动它。');
  String get undoPoint => _('Remove last point', '删除上一个点');
  String get keepDrawing => _('Save drawing', '保存画线');

  // Beside another video.
  String get mine => _('This set', '这一组');
  String get other => _('The other one', '对照视频');
  String get compareHint =>
      _('Move each video to the same moment, then play both.', '先把两个视频移到同一时刻，再一起播放。');
  String get cannotCompare => _('Go back and choose another one.', '请返回并选择另一个。');
  String get playBoth => _('Play both', '一起播放');
  String get again => _('Back to where they began', '回到开始的位置');

  // In a file.
  String get pack => _('Back up this video', '备份这个视频');
  String get packSub => _('With its notes, in a file of Fittin', '连同备注，保存为 Fittin 文件');
  String get packTitle => _('Save a file with this video?', '将这个视频保存为文件？');
  String get packBody => _(
    'The file holds the original video and your notes. Anyone who has the file can see them. '
        'Fittin brings them back to this set.',
    '文件包含原始视频和你的备注，拿到文件的人都能看到。Fittin 可以用它把视频恢复到这一组。',
  );
  String get packYes => _('Save the file', '保存文件');
  String get packGone => _('The file of this video is gone', '这个视频的文件已不存在');
  String get packFailed => _('The file could not be saved', '无法保存文件');
  String get fromFile => _('From a backup of videos', '从视频备份恢复');
  String get noPack => _('This is no backup of videos, or it is damaged', '这不是视频备份，或文件已损坏');
  String get videos => _('Videos of sets', '每组的视频');
  String get videosSub =>
      _('Back them up or bring them back. They are in no other file.', '备份或恢复。其他导出文件都不包含视频。');
  String get videosNone => _(
    'You have no videos yet. Add one to a set you have done, or bring yours back from a file.',
    '还没有视频。可以给完成的一组添加视频，或从文件恢复。',
  );
  String videosHere(int count, double bytes) {
    final size = '${(bytes / 1e6).toStringAsFixed(bytes < 1e7 ? 1 : 0)} MB';
    return _(
      '${count == 1 ? '1 video' : '$count videos'} on this device, $size. The file holds the '
          'original videos and your notes. Anyone who has it can see them.',
      '这台设备上有 $count 个视频，共 $size。文件包含原始视频和你的备注，拿到文件的人都能看到。',
    );
  }

  String get packAll => _('Back up all videos', '备份全部视频');
  String get bringBack => _('Bring videos back', '恢复视频');

  /// What became of the videos of a file.
  String broughtBack({
    required int fresh,
    required int there,
    required int noSet,
    required int damaged,
  }) {
    String some(int count, String verb) => '$count ${count == 1 ? 'video' : 'videos'} $verb';
    return [
      if (fresh > 0) _('${some(fresh, fresh == 1 ? 'is' : 'are')} back', '已恢复 $fresh 个视频'),
      if (there > 0) _('${some(there, there == 1 ? 'was' : 'were')} there already', '$there 个已经存在'),
      if (noSet > 0)
        _(
          '${some(noSet, noSet == 1 ? 'belongs' : 'belong')} to a set that is not here',
          '$noSet 个找不到对应的组',
        ),
      if (damaged > 0) _('${some(damaged, 'cannot')} be read', '$damaged 个无法读取'),
    ].join(s.zh ? '，' : ', ');
  }
}

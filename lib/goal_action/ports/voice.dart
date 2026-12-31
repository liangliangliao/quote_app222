import '../../voice_lab/eleven_labs_service.dart';
import '../../voice_lab/multi_provider_tts_service.dart';
import '../../voice_lab/voice_lab_dao.dart';
import '../../voice_lab/voice_lab_models.dart';
import 'contract.dart';

/// No goal title, requirement, result, or previous conversation is sent to TTS.
/// Record deletion is scoped to prompts created by this action.
Future<WorkTask> voiceTask(WorkOrder o) async {
  await VoiceLabDao.ensureTablesOn(o.db);
  final tag = 'goal_action_${o.linkId}';
  if (o.operation == '38.3') {
    final audio = (await o.db
            .query('tts_audio_file', where: 'module_name=?', whereArgs: [tag]))
        .map(TtsAudioFile.fromMap)
        .toList();
    if (audio.isEmpty) throw StateError('此行动没有已保存的专属提示音。');
    return WorkTask(
        title: '删除本次行动的提示音',
        description: '删除选中的本机语音库文件和记录。已另行下载的文件不受影响。',
        writes: true,
        button: '确认删除所选提示音',
        fields: [
          WorkField('audio', '本次行动的录音', options: {
            for (final a in audio)
              a.id: '${a.voiceDisplayName} · ${a.sourceText}'
          }),
          const WorkField('decision', '是否删除', options: {'delete': '我确认永久删除这一项'})
        ],
        submit: (v) async {
          final item = audio.singleWhere((a) => a.id == v['audio']);
          if (v['decision'] != 'delete') throw StateError('请确认是否删除。');
          final current = await o.db.query('tts_audio_file',
              where: 'id=? AND module_name=? AND audio_file_path=?',
              whereArgs: [item.id, tag, item.audioFilePath]);
          if (current.length != 1) throw StateError('原音频已有变化，请返回重新选择。');
          await ElevenLabsService().deleteAudioRecordAndFile(item);
          return const WorkResult(text: '已删除这次选中的行动提示音。');
        });
  }
  final voices = (await o.db.query('voice_profile', where: "status='ready'"))
      .map(VoiceProfile.fromMap)
      .where((p) =>
          const ['minimax', 'elevenlabs', 'resemble'].contains(p.provider))
      .toList();
  final synth = o.operation == '38.2';
  if (synth && voices.isEmpty) throw StateError('本机暂无就绪的语音档案。请先在语音配置中添加音色。');
  return WorkTask(
      title: synth ? '为当前行动合成一句提示' : '选取声音与行动提示',
      description: synth
          ? '只将下方短句发送给所选音色的服务商，可能消耗语音额度。合成后保存在本机语音库。请勿填写私人资料。'
          : '读取本机可用的音色名称。只带回你选的短句和声音，不生成音频、不启用闹钟。',
      fields: [
        WorkField('voice', '选用声音', options: {
          if (!synth) 'text': '只用文字提醒',
          for (final p in voices) p.id: '${p.displayName} · ${p.provider}'
        }),
        WorkField('line', '提示短句（最多 120 字）',
            initial: synth
                ? (o.sourceModule == 38 ? o.sourceData['line'] : null) ??
                    '到了约定的时间，先做第一步。'
                : o.first),
        if (synth)
          const WorkField('send', '分享范围',
              options: {'yes': '我有权使用该音色，同意仅发送这句提示'})
      ],
      writes: synth,
      button: synth ? '发送短句并合成' : '带回提示草稿',
      submit: (v) async {
        final line = v['line']!;
        if (line.runes.length > 120) throw StateError('请把短句缩短到 120 字以内。');
        final p = voices.where((e) => e.id == v['voice']).firstOrNull;
        if (!synth)
          return WorkResult(
              text: '${p?.displayName ?? '文字提醒'} · $line',
              data: {'line': line, 'voiceId': p?.id});
        if (p == null || v['send'] != 'yes')
          throw StateError('请选取可用声音并核对分享范围。');
        final service = MultiProviderTtsService();
        final audio = await switch (p.provider) {
          'elevenlabs' => ElevenLabsService()
              .synthesizeAndSave(text: line, voiceProfile: p, moduleName: tag),
          'minimax' => service.synthesizeMiniMaxAndSave(
              text: line,
              voiceId: p.elevenlabsVoiceId,
              voiceProfileId: p.id,
              voiceDisplayName: p.displayName,
              moduleName: tag),
          'resemble' => service.synthesizeResembleAndSave(
              text: line,
              voiceUuid: p.elevenlabsVoiceId,
              voiceProfileId: p.id,
              voiceDisplayName: p.displayName,
              moduleName: tag),
          _ => throw StateError('请选择支持的音色。')
        };
        return WorkResult(
            text: '已生成提示音 · ${p.displayName} · $line',
            recordId: audio.id,
            data: {'line': line, 'voiceId': p.id});
      });
}

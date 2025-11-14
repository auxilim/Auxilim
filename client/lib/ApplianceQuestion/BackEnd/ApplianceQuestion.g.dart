// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ApplianceQuestion.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ApplianceQuestionAdapter extends TypeAdapter<ApplianceQuestion> {
  @override
  final int typeId = 1;

  @override
  ApplianceQuestion read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ApplianceQuestion(
      fields[0] as int,
      fields[1] as String,
      fields[2] as String,
      fields[3] as String,
      fields[4] as String,
      fields[5] as String,
      fields[6] as bool,
      fields[7] as int,
      fields[8] as int,
    );
  }

  @override
  void write(BinaryWriter writer, ApplianceQuestion obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.questionText)
      ..writeByte(2)
      ..write(obj.questionType)
      ..writeByte(3)
      ..write(obj.answerPropositions)
      ..writeByte(4)
      ..write(obj.userAnswer)
      ..writeByte(5)
      ..write(obj.jobOfferId)
      ..writeByte(6)
      ..write(obj.optional)
      ..writeByte(7)
      ..write(obj.userId)
      ..writeByte(8)
      ..write(obj.searchProfileId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplianceQuestionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

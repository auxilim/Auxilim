// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'JobOffer.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class JobOfferAdapter extends TypeAdapter<JobOffer> {
  @override
  final int typeId = 0;

  @override
  JobOffer read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return JobOffer(
      fields[0] as String,
      fields[1] as String,
      fields[2] as String,
      fields[3] as String,
      fields[4] as String,
      fields[5] as String,
      fields[6] as String,
      fields[7] as int,
      fields[8] as int,
      fields[9] as int,
      fields[10] as String,
    );
  }

  @override
  void write(BinaryWriter writer, JobOffer obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.jobOfferTitle)
      ..writeByte(2)
      ..write(obj.jobOfferLocation)
      ..writeByte(3)
      ..write(obj.jobOfferDescription)
      ..writeByte(4)
      ..write(obj.jobOfferCompany)
      ..writeByte(5)
      ..write(obj.jobOfferApplyManner)
      ..writeByte(6)
      ..write(obj.jobOfferStatus)
      ..writeByte(7)
      ..write(obj.jobOfferApplianceCompletionTime)
      ..writeByte(8)
      ..write(obj.userSearchProfileId)
      ..writeByte(9)
      ..write(obj.userId)
      ..writeByte(10)
      ..write(obj.applianceDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JobOfferAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

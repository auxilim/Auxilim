// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'SearchProfile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SearchProfileAdapter extends TypeAdapter<SearchProfile> {
  @override
  final int typeId = 2;

  @override
  SearchProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SearchProfile(
      fields[0] as int,
      fields[1] as int,
      fields[2] as String,
      fields[3] as String,
      fields[4] as String,
      fields[5] as String,
      fields[6] as String,
      fields[7] as String,
      fields[8] as String,
    );
  }

  @override
  void write(BinaryWriter writer, SearchProfile obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.searchProfileTitle)
      ..writeByte(3)
      ..write(obj.searchProfileLocation)
      ..writeByte(4)
      ..write(obj.searchProfileStatus)
      ..writeByte(5)
      ..write(obj.resumePath)
      ..writeByte(6)
      ..write(obj.userExperienceCompany)
      ..writeByte(7)
      ..write(obj.userExperienceTitle)
      ..writeByte(8)
      ..write(obj.advancedSearchJson);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

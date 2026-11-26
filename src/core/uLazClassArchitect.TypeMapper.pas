{******************************************************************************
  LazClassArchitect - Lazarus IDE Extension for Visual Class Design &
  Firebird 5.0 Reverse Engineering (DB-to-Class / DAO Generator)

  Unit: uLazClassArchitect.TypeMapper.pas
  Layer: Core (Firebird 5.0 RDB$FIELD_TYPE / SUB_TYPE / SCALE -> Free Pascal types)
******************************************************************************}
unit uLazClassArchitect.TypeMapper;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  // Firebird 5.0 RDB$FIELDS.RDB$FIELD_TYPE constants
  FB_TYPE_SMALLINT        = 7;   // SHORT (16-bit)
  FB_TYPE_INTEGER         = 8;   // LONG (32-bit)
  FB_TYPE_QUAD            = 9;   // QUAD
  FB_TYPE_FLOAT           = 10;  // FLOAT (single precision)
  FB_TYPE_DATE            = 12;  // DATE (Dialect 3)
  FB_TYPE_TIME            = 13;  // TIME (without timezone)
  FB_TYPE_CHAR            = 14;  // TEXT / CHAR
  FB_TYPE_INT64           = 16;  // BIGINT / NUMERIC / DECIMAL (64-bit)
  FB_TYPE_BOOLEAN         = 23;  // BOOLEAN (Firebird 3.0 - 5.0)
  FB_TYPE_DECFLOAT16      = 24;  // DECFLOAT(16) (Firebird 4.0 - 5.0)
  FB_TYPE_DECFLOAT34      = 25;  // DECFLOAT(34) (Firebird 4.0 - 5.0)
  FB_TYPE_INT128          = 26;  // INT128 / NUMERIC(38) (Firebird 4.0 - 5.0)
  FB_TYPE_DOUBLE          = 27;  // DOUBLE PRECISION
  FB_TYPE_TIME_TZ         = 28;  // TIME WITH TIME ZONE (Firebird 4.0 - 5.0)
  FB_TYPE_TIMESTAMP_TZ    = 29;  // TIMESTAMP WITH TIME ZONE (Firebird 4.0 - 5.0)
  FB_TYPE_TIME_TZ_EX      = 30;  // EXTENDED TIME WITH TIME ZONE
  FB_TYPE_TIMESTAMP_TZ_EX = 31;  // EXTENDED TIMESTAMP WITH TIME ZONE
  FB_TYPE_TIMESTAMP       = 35;  // TIMESTAMP (without timezone)
  FB_TYPE_VARCHAR         = 37;  // VARYING / VARCHAR
  FB_TYPE_CSTRING         = 40;  // CSTRING
  FB_TYPE_BLOB_ID         = 45;  // BLOB_ID
  FB_TYPE_BLOB            = 261; // BLOB (SubType 0 = Binary, SubType 1 = Text)

type
  { TFirebirdTypeMapper }
  TFirebirdTypeMapper = class
  public
    class function MapToPascalType(AFieldType, AFieldSubType: SmallInt;
      AFieldScale, AFieldPrecision: SmallInt; ACharLength: Integer;
      const ACharSetName, ADomainName: string): string; static;

    class function DescribeFirebirdSQLType(AFieldType, AFieldSubType: SmallInt;
      AFieldScale, AFieldPrecision: SmallInt; ACharLength, AFieldLength: Integer;
      const ACharSetName: string): string; static;

    class function DefaultZeroValueForPascalType(const APascalType: string): string; static;
    class function SQLDBDatasetGetterForPascalType(const APascalType: string): string; static;
  end;

implementation

{ TFirebirdTypeMapper }

class function TFirebirdTypeMapper.MapToPascalType(
  AFieldType, AFieldSubType: SmallInt;
  AFieldScale, AFieldPrecision: SmallInt; ACharLength: Integer;
  const ACharSetName, ADomainName: string): string;
var
  LDomainUpper, LCharSetUpper: string;
begin
  LDomainUpper := UpperCase(Trim(ADomainName));
  LCharSetUpper := UpperCase(Trim(ACharSetName));

  // Heuristic for common boolean domains in legacy Firebird tables migrated to FB 5.0
  if (Pos('BOOL', LDomainUpper) > 0) or (Pos('LOGICO', LDomainUpper) > 0) then
    if AFieldType in [FB_TYPE_SMALLINT, FB_TYPE_CHAR, FB_TYPE_BOOLEAN] then
      Exit('Boolean');

  // scaled numeric / decimal stored inside SMALLINT, INTEGER, INT64, or INT128
  if (AFieldScale < 0) or (AFieldSubType in [1, 2]) then
  begin
    if AFieldType in [FB_TYPE_SMALLINT, FB_TYPE_INTEGER, FB_TYPE_INT64, FB_TYPE_INT128, FB_TYPE_DOUBLE] then
    begin
      if (AFieldScale = 0) and (AFieldSubType in [1, 2]) then
      begin
        case AFieldType of
          FB_TYPE_SMALLINT: Exit('SmallInt');
          FB_TYPE_INTEGER:  Exit('Integer');
          FB_TYPE_INT64:    Exit('Int64');
        else
          Exit('Int64');
        end;
      end;
      // Currency handles up to 4 decimal places accurately in Free Pascal
      if Abs(AFieldScale) <= 4 then
        Exit('Currency')
      else
        Exit('Double');
    end;
  end;

  case AFieldType of
    FB_TYPE_SMALLINT:
      Result := 'SmallInt';

    FB_TYPE_INTEGER:
      Result := 'Integer';

    FB_TYPE_INT64:
      Result := 'Int64';

    FB_TYPE_INT128:
      begin
        if AFieldScale < 0 then
          Result := 'Double'
        else
          Result := 'Int64';
      end;

    FB_TYPE_FLOAT:
      Result := 'Single';

    FB_TYPE_DOUBLE,
    FB_TYPE_DECFLOAT16,
    FB_TYPE_DECFLOAT34:
      Result := 'Double';

    FB_TYPE_BOOLEAN:
      Result := 'Boolean';

    FB_TYPE_DATE:
      Result := 'TDate';

    FB_TYPE_TIME,
    FB_TYPE_TIME_TZ,
    FB_TYPE_TIME_TZ_EX:
      Result := 'TTime';

    FB_TYPE_TIMESTAMP,
    FB_TYPE_TIMESTAMP_TZ,
    FB_TYPE_TIMESTAMP_TZ_EX:
      Result := 'TDateTime';

    FB_TYPE_CHAR,
    FB_TYPE_VARCHAR,
    FB_TYPE_CSTRING:
      begin
        if (LCharSetUpper = 'OCTETS') and (ACharLength = 16) then
          Result := 'TBytes'
        else if LCharSetUpper = 'OCTETS' then
          Result := 'TBytes'
        else
          Result := 'string';
      end;

    FB_TYPE_BLOB:
      begin
        if AFieldSubType = 1 then
          Result := 'string' // BLOB SUB_TYPE TEXT
        else
          Result := 'TBytes'; // BLOB SUB_TYPE BINARY
      end;
  else
    Result := 'Variant';
  end;
  if (ACharLength < 0) and (AFieldPrecision < 0) then
    ; // suppress unused parameter hint
end;

class function TFirebirdTypeMapper.DescribeFirebirdSQLType(
  AFieldType, AFieldSubType: SmallInt;
  AFieldScale, AFieldPrecision: SmallInt; ACharLength, AFieldLength: Integer;
  const ACharSetName: string): string;
var
  LEffectiveLen: Integer;
  LScaleAbs: Integer;
  LPrec: Integer;
begin
  LEffectiveLen := ACharLength;
  if LEffectiveLen <= 0 then
    LEffectiveLen := AFieldLength;

  if (AFieldScale < 0) or ((AFieldType in [FB_TYPE_SMALLINT, FB_TYPE_INTEGER, FB_TYPE_INT64, FB_TYPE_INT128]) and (AFieldSubType in [1, 2])) then
  begin
    LScaleAbs := Abs(AFieldScale);
    LPrec := AFieldPrecision;
    if LPrec <= 0 then
    begin
      case AFieldType of
        FB_TYPE_SMALLINT: LPrec := 4;
        FB_TYPE_INTEGER:  LPrec := 9;
        FB_TYPE_INT64:    LPrec := 18;
        FB_TYPE_INT128:   LPrec := 38;
      else
        LPrec := 18;
      end;
    end;
    if AFieldSubType = 2 then
      Exit(Format('DECIMAL(%d,%d)', [LPrec, LScaleAbs]))
    else
      Exit(Format('NUMERIC(%d,%d)', [LPrec, LScaleAbs]));
  end;

  case AFieldType of
    FB_TYPE_SMALLINT:        Result := 'SMALLINT';
    FB_TYPE_INTEGER:         Result := 'INTEGER';
    FB_TYPE_INT64:           Result := 'BIGINT';
    FB_TYPE_INT128:          Result := 'INT128';
    FB_TYPE_FLOAT:           Result := 'FLOAT';
    FB_TYPE_DOUBLE:          Result := 'DOUBLE PRECISION';
    FB_TYPE_DECFLOAT16:      Result := 'DECFLOAT(16)';
    FB_TYPE_DECFLOAT34:      Result := 'DECFLOAT(34)';
    FB_TYPE_BOOLEAN:         Result := 'BOOLEAN';
    FB_TYPE_DATE:            Result := 'DATE';
    FB_TYPE_TIME:            Result := 'TIME';
    FB_TYPE_TIME_TZ,
    FB_TYPE_TIME_TZ_EX:      Result := 'TIME WITH TIME ZONE';
    FB_TYPE_TIMESTAMP:       Result := 'TIMESTAMP';
    FB_TYPE_TIMESTAMP_TZ,
    FB_TYPE_TIMESTAMP_TZ_EX: Result := 'TIMESTAMP WITH TIME ZONE';
    FB_TYPE_CHAR:
      begin
        Result := Format('CHAR(%d)', [LEffectiveLen]);
        if Trim(ACharSetName) <> '' then
          Result := Result + ' CHARACTER SET ' + Trim(ACharSetName);
      end;
    FB_TYPE_VARCHAR,
    FB_TYPE_CSTRING:
      begin
        Result := Format('VARCHAR(%d)', [LEffectiveLen]);
        if Trim(ACharSetName) <> '' then
          Result := Result + ' CHARACTER SET ' + Trim(ACharSetName);
      end;
    FB_TYPE_BLOB:
      begin
        if AFieldSubType = 1 then
          Result := 'BLOB SUB_TYPE TEXT'
        else
          Result := 'BLOB SUB_TYPE BINARY';
      end;
  else
    Result := Format('FB_TYPE_%d', [AFieldType]);
  end;
end;

class function TFirebirdTypeMapper.DefaultZeroValueForPascalType(const APascalType: string): string;
var
  LNorm: string;
begin
  LNorm := LowerCase(Trim(APascalType));
  if (LNorm = 'string') or (LNorm = 'ansistring') or (LNorm = 'unicodestring') or (LNorm = 'widestring') then
    Result := ''''''
  else if (LNorm = 'integer') or (LNorm = 'smallint') or (LNorm = 'shortint') or
          (LNorm = 'byte') or (LNorm = 'word') or (LNorm = 'longint') or
          (LNorm = 'cardinal') or (LNorm = 'int64') or (LNorm = 'qword') then
    Result := '0'
  else if (LNorm = 'double') or (LNorm = 'single') or (LNorm = 'extended') or
          (LNorm = 'currency') or (LNorm = 'real') or (LNorm = 'tdate') or
          (LNorm = 'ttime') or (LNorm = 'tdatetime') then
    Result := '0.0'
  else if LNorm = 'boolean' then
    Result := 'False'
  else if LNorm = 'tbytes' then
    Result := 'nil'
  else
    Result := 'Default(' + APascalType + ')';
end;

class function TFirebirdTypeMapper.SQLDBDatasetGetterForPascalType(const APascalType: string): string;
var
  LNorm: string;
begin
  LNorm := LowerCase(Trim(APascalType));
  if (LNorm = 'string') or (LNorm = 'ansistring') or (LNorm = 'unicodestring') then
    Result := 'AsString'
  else if (LNorm = 'integer') or (LNorm = 'smallint') or (LNorm = 'longint') or (LNorm = 'byte') or (LNorm = 'word') then
    Result := 'AsInteger'
  else if (LNorm = 'int64') or (LNorm = 'qword') then
    Result := 'AsLargeInt'
  else if LNorm = 'currency' then
    Result := 'AsCurrency'
  else if (LNorm = 'double') or (LNorm = 'single') or (LNorm = 'extended') or (LNorm = 'real') then
    Result := 'AsFloat'
  else if LNorm = 'boolean' then
    Result := 'AsBoolean'
  else if (LNorm = 'tdatetime') or (LNorm = 'tdate') or (LNorm = 'ttime') then
    Result := 'AsDateTime'
  else if LNorm = 'tbytes' then
    Result := 'AsBytes'
  else
    Result := 'AsVariant';
end;

end.

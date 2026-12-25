// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-copyarray-method
// Scope: in-scope
// Fixtures used: own objects "COL RABVT ..." (ids 86050 to 86053)
// Probe: written for aldevtools/BusinessCentral.AL.Runner#10642. (1) An array that a procedure returns with exit(A), where A is its
//   by-value array parameter, or fills with CopyArray(Result, A, 1), and an element of it read after the return, per element type.
//   (2) Json elements that CopyArray copied into a returned array. (3) What CopyArray leaves of the destination record.
// BC versions: 27.5, 28.5, 29.0
// Result: measured on BC 28.5; the pull request CI run confirms the other versions.

table 86050 "COL RABVT Rec"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
        key(ByName; Name) { }
    }
}

enum 86051 "COL RABVT Color"
{
    Extensible = false;
    value(0; Zero) { }
    value(1; One) { }
    value(2; Two) { }
    value(3; Three) { }
}

codeunit 86052 "COL RABVT Provider"
{
    var
        GText: array[3] of Text[20];
        GCode: array[3] of Code[20];
        GDec: array[3] of Decimal;
        GBool: array[3] of Boolean;
        GDate: array[3] of Date;
        GDateTime: array[3] of DateTime;
        GGuid: array[3] of Guid;
        GEnum: array[3] of Enum "COL RABVT Color";
        GOption: array[3] of Option o0,o1,o2,o3;
        GRecordId: array[3] of RecordId;
        GJsonObject: array[3] of JsonObject;
        GJsonArray: array[3] of JsonArray;
        GJsonToken: array[3] of JsonToken;
        GJsonValue: array[3] of JsonValue;

    procedure SeedText()
    begin
        GText[1] := 'v1';
        GText[2] := 'v2';
        GText[3] := 'v3';
    end;

    local procedure EchoText(A: array[3] of Text[20]): array[3] of Text[20]
    begin
        exit(A);
    end;

    local procedure CopyText(A: array[3] of Text[20]) R: array[3] of Text[20]
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitText(): array[3] of Text[20]
    begin
        exit(EchoText(GText));
    end;

    procedure ByCopyText(): array[3] of Text[20]
    begin
        exit(CopyText(GText));
    end;

    procedure SeedCode()
    begin
        GCode[1] := 'V1';
        GCode[2] := 'V2';
        GCode[3] := 'V3';
    end;

    local procedure EchoCode(A: array[3] of Code[20]): array[3] of Code[20]
    begin
        exit(A);
    end;

    local procedure CopyCode(A: array[3] of Code[20]) R: array[3] of Code[20]
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitCode(): array[3] of Code[20]
    begin
        exit(EchoCode(GCode));
    end;

    procedure ByCopyCode(): array[3] of Code[20]
    begin
        exit(CopyCode(GCode));
    end;

    procedure SeedDec()
    begin
        GDec[1] := 1 + 0.5;
        GDec[2] := 2 + 0.5;
        GDec[3] := 3 + 0.5;
    end;

    local procedure EchoDec(A: array[3] of Decimal): array[3] of Decimal
    begin
        exit(A);
    end;

    local procedure CopyDec(A: array[3] of Decimal) R: array[3] of Decimal
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitDec(): array[3] of Decimal
    begin
        exit(EchoDec(GDec));
    end;

    procedure ByCopyDec(): array[3] of Decimal
    begin
        exit(CopyDec(GDec));
    end;

    procedure SeedBool()
    begin
        GBool[1] := true;
        GBool[2] := true;
        GBool[3] := true;
    end;

    local procedure EchoBool(A: array[3] of Boolean): array[3] of Boolean
    begin
        exit(A);
    end;

    local procedure CopyBool(A: array[3] of Boolean) R: array[3] of Boolean
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitBool(): array[3] of Boolean
    begin
        exit(EchoBool(GBool));
    end;

    procedure ByCopyBool(): array[3] of Boolean
    begin
        exit(CopyBool(GBool));
    end;

    procedure SeedDate()
    begin
        GDate[1] := DMY2Date(1, 1, 2020);
        GDate[2] := DMY2Date(2, 1, 2020);
        GDate[3] := DMY2Date(3, 1, 2020);
    end;

    local procedure EchoDate(A: array[3] of Date): array[3] of Date
    begin
        exit(A);
    end;

    local procedure CopyDate(A: array[3] of Date) R: array[3] of Date
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitDate(): array[3] of Date
    begin
        exit(EchoDate(GDate));
    end;

    procedure ByCopyDate(): array[3] of Date
    begin
        exit(CopyDate(GDate));
    end;

    procedure SeedDateTime()
    begin
        GDateTime[1] := CreateDateTime(DMY2Date(1, 1, 2020), 120000T);
        GDateTime[2] := CreateDateTime(DMY2Date(2, 1, 2020), 120000T);
        GDateTime[3] := CreateDateTime(DMY2Date(3, 1, 2020), 120000T);
    end;

    local procedure EchoDateTime(A: array[3] of DateTime): array[3] of DateTime
    begin
        exit(A);
    end;

    local procedure CopyDateTime(A: array[3] of DateTime) R: array[3] of DateTime
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitDateTime(): array[3] of DateTime
    begin
        exit(EchoDateTime(GDateTime));
    end;

    procedure ByCopyDateTime(): array[3] of DateTime
    begin
        exit(CopyDateTime(GDateTime));
    end;

    procedure SeedGuid()
    begin
        Evaluate(GGuid[1], '{00000001-1111-1111-1111-111111111111}');
        Evaluate(GGuid[2], '{00000002-1111-1111-1111-111111111111}');
        Evaluate(GGuid[3], '{00000003-1111-1111-1111-111111111111}');
    end;

    local procedure EchoGuid(A: array[3] of Guid): array[3] of Guid
    begin
        exit(A);
    end;

    local procedure CopyGuid(A: array[3] of Guid) R: array[3] of Guid
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitGuid(): array[3] of Guid
    begin
        exit(EchoGuid(GGuid));
    end;

    procedure ByCopyGuid(): array[3] of Guid
    begin
        exit(CopyGuid(GGuid));
    end;

    procedure SeedEnum()
    begin
        GEnum[1] := Enum::"COL RABVT Color".FromInteger(1);
        GEnum[2] := Enum::"COL RABVT Color".FromInteger(2);
        GEnum[3] := Enum::"COL RABVT Color".FromInteger(3);
    end;

    local procedure EchoEnum(A: array[3] of Enum "COL RABVT Color"): array[3] of Enum "COL RABVT Color"
    begin
        exit(A);
    end;

    local procedure CopyEnum(A: array[3] of Enum "COL RABVT Color") R: array[3] of Enum "COL RABVT Color"
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitEnum(): array[3] of Enum "COL RABVT Color"
    begin
        exit(EchoEnum(GEnum));
    end;

    procedure ByCopyEnum(): array[3] of Enum "COL RABVT Color"
    begin
        exit(CopyEnum(GEnum));
    end;

    procedure SeedOption()
    begin
        GOption[1] := 1;
        GOption[2] := 2;
        GOption[3] := 3;
    end;

    local procedure EchoOption(A: array[3] of Option o0,o1,o2,o3): array[3] of Option o0,o1,o2,o3
    begin
        exit(A);
    end;

    local procedure CopyOption(A: array[3] of Option o0,o1,o2,o3) R: array[3] of Option o0,o1,o2,o3
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitOption(): array[3] of Option o0,o1,o2,o3
    begin
        exit(EchoOption(GOption));
    end;

    procedure ByCopyOption(): array[3] of Option o0,o1,o2,o3
    begin
        exit(CopyOption(GOption));
    end;

    procedure SeedRecordId()
    var
        Row: Record "COL RABVT Rec";
    begin
        Row.Code := 'V1'; GRecordId[1] := Row.RecordId();
        Row.Code := 'V2'; GRecordId[2] := Row.RecordId();
        Row.Code := 'V3'; GRecordId[3] := Row.RecordId();
    end;

    local procedure EchoRecordId(A: array[3] of RecordId): array[3] of RecordId
    begin
        exit(A);
    end;

    local procedure CopyRecordId(A: array[3] of RecordId) R: array[3] of RecordId
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitRecordId(): array[3] of RecordId
    begin
        exit(EchoRecordId(GRecordId));
    end;

    procedure ByCopyRecordId(): array[3] of RecordId
    begin
        exit(CopyRecordId(GRecordId));
    end;

    procedure SeedJsonObject()
    begin
        Clear(GJsonObject[1]); GJsonObject[1].Add('k', 'v1');
        Clear(GJsonObject[2]); GJsonObject[2].Add('k', 'v2');
        Clear(GJsonObject[3]); GJsonObject[3].Add('k', 'v3');
    end;

    local procedure EchoJsonObject(A: array[3] of JsonObject): array[3] of JsonObject
    begin
        exit(A);
    end;

    local procedure CopyJsonObject(A: array[3] of JsonObject) R: array[3] of JsonObject
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitJsonObject(): array[3] of JsonObject
    begin
        exit(EchoJsonObject(GJsonObject));
    end;

    procedure ByCopyJsonObject(): array[3] of JsonObject
    begin
        exit(CopyJsonObject(GJsonObject));
    end;

    procedure SeedJsonArray()
    begin
        Clear(GJsonArray[1]); GJsonArray[1].Add('v1');
        Clear(GJsonArray[2]); GJsonArray[2].Add('v2');
        Clear(GJsonArray[3]); GJsonArray[3].Add('v3');
    end;

    local procedure EchoJsonArray(A: array[3] of JsonArray): array[3] of JsonArray
    begin
        exit(A);
    end;

    local procedure CopyJsonArray(A: array[3] of JsonArray) R: array[3] of JsonArray
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitJsonArray(): array[3] of JsonArray
    begin
        exit(EchoJsonArray(GJsonArray));
    end;

    procedure ByCopyJsonArray(): array[3] of JsonArray
    begin
        exit(CopyJsonArray(GJsonArray));
    end;

    procedure SeedJsonToken()
    var
        Jo: JsonObject;
    begin
        Clear(Jo); Jo.Add('k', 'v1'); GJsonToken[1] := Jo.AsToken();
        Clear(Jo); Jo.Add('k', 'v2'); GJsonToken[2] := Jo.AsToken();
        Clear(Jo); Jo.Add('k', 'v3'); GJsonToken[3] := Jo.AsToken();
    end;

    local procedure EchoJsonToken(A: array[3] of JsonToken): array[3] of JsonToken
    begin
        exit(A);
    end;

    local procedure CopyJsonToken(A: array[3] of JsonToken) R: array[3] of JsonToken
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitJsonToken(): array[3] of JsonToken
    begin
        exit(EchoJsonToken(GJsonToken));
    end;

    procedure ByCopyJsonToken(): array[3] of JsonToken
    begin
        exit(CopyJsonToken(GJsonToken));
    end;

    procedure SeedJsonValue()
    begin
        GJsonValue[1].SetValue('v1');
        GJsonValue[2].SetValue('v2');
        GJsonValue[3].SetValue('v3');
    end;

    local procedure EchoJsonValue(A: array[3] of JsonValue): array[3] of JsonValue
    begin
        exit(A);
    end;

    local procedure CopyJsonValue(A: array[3] of JsonValue) R: array[3] of JsonValue
    begin
        CopyArray(R, A, 1);
    end;

    procedure ByExitJsonValue(): array[3] of JsonValue
    begin
        exit(EchoJsonValue(GJsonValue));
    end;

    procedure ByCopyJsonValue(): array[3] of JsonValue
    begin
        exit(CopyJsonValue(GJsonValue));
    end;

    local procedure CopyObjects() R: array[3] of JsonObject
    begin
        CopyArray(R, GJsonObject, 1);
    end;

    procedure Copied(): array[3] of JsonObject
    begin
        exit(CopyObjects());
    end;

    procedure SourceText(): Text
    var
        S: Text;
    begin
        GJsonObject[2].WriteTo(S);
        exit(S);
    end;
}

codeunit 86053 "COL RABVT Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    // Expect: v2
    [Test]
    procedure Text_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedText();
        S := P.ByExitText()[2];
        Assert.AreEqual('v2', S, 'element');
    end;

    // Expect: v2
    [Test]
    procedure Text_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedText();
        S := P.ByCopyText()[2];
        Assert.AreEqual('v2', S, 'element');
    end;

    // Expect: V2
    [Test]
    procedure Code_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedCode();
        S := P.ByExitCode()[2];
        Assert.AreEqual('V2', S, 'element');
    end;

    // Expect: V2
    [Test]
    procedure Code_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedCode();
        S := P.ByCopyCode()[2];
        Assert.AreEqual('V2', S, 'element');
    end;

    // Expect: 2.5
    [Test]
    procedure Dec_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDec();
        S := Format(P.ByExitDec()[2], 0, 9);
        Assert.AreEqual('2.5', S, 'element');
    end;

    // Expect: 2.5
    [Test]
    procedure Dec_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDec();
        S := Format(P.ByCopyDec()[2], 0, 9);
        Assert.AreEqual('2.5', S, 'element');
    end;

    // Expect: true
    [Test]
    procedure Bool_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedBool();
        S := Format(P.ByExitBool()[2], 0, 9);
        Assert.AreEqual('true', S, 'element');
    end;

    // Expect: true
    [Test]
    procedure Bool_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedBool();
        S := Format(P.ByCopyBool()[2], 0, 9);
        Assert.AreEqual('true', S, 'element');
    end;

    // Expect: 2020-01-02
    [Test]
    procedure Date_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDate();
        S := Format(P.ByExitDate()[2], 0, 9);
        Assert.AreEqual('2020-01-02', S, 'element');
    end;

    // Expect: 2020-01-02
    [Test]
    procedure Date_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDate();
        S := Format(P.ByCopyDate()[2], 0, 9);
        Assert.AreEqual('2020-01-02', S, 'element');
    end;

    // Expect: 2020-01-02 12:00:00
    [Test]
    procedure DateTime_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDateTime();
        S := Format(DT2Date(P.ByExitDateTime()[2]), 0, 9) + ' ' + Format(DT2Time(P.ByExitDateTime()[2]), 0, 9);
        Assert.AreEqual('2020-01-02 12:00:00', S, 'element');
    end;

    // Expect: 2020-01-02 12:00:00
    [Test]
    procedure DateTime_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedDateTime();
        S := Format(DT2Date(P.ByCopyDateTime()[2]), 0, 9) + ' ' + Format(DT2Time(P.ByCopyDateTime()[2]), 0, 9);
        Assert.AreEqual('2020-01-02 12:00:00', S, 'element');
    end;

    // Expect: {00000002-1111-1111-1111-111111111111}
    [Test]
    procedure Guid_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedGuid();
        S := Format(P.ByExitGuid()[2]);
        Assert.AreEqual('{00000002-1111-1111-1111-111111111111}', S, 'element');
    end;

    // Expect: {00000002-1111-1111-1111-111111111111}
    [Test]
    procedure Guid_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedGuid();
        S := Format(P.ByCopyGuid()[2]);
        Assert.AreEqual('{00000002-1111-1111-1111-111111111111}', S, 'element');
    end;

    // Expect: 2
    [Test]
    procedure Enum_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedEnum();
        S := Format(P.ByExitEnum()[2].AsInteger());
        Assert.AreEqual('2', S, 'element');
    end;

    // Expect: 2
    [Test]
    procedure Enum_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedEnum();
        S := Format(P.ByCopyEnum()[2].AsInteger());
        Assert.AreEqual('2', S, 'element');
    end;

    // Expect: 2
    [Test]
    procedure Option_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
        Ord: Integer;
    begin
        P.SeedOption();
        Ord := P.ByExitOption()[2]; S := Format(Ord);
        Assert.AreEqual('2', S, 'element');
    end;

    // Expect: 2
    [Test]
    procedure Option_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
        Ord: Integer;
    begin
        P.SeedOption();
        Ord := P.ByCopyOption()[2]; S := Format(Ord);
        Assert.AreEqual('2', S, 'element');
    end;

    // Expect: COL RABVT Rec: V2
    [Test]
    procedure RecordId_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedRecordId();
        S := Format(P.ByExitRecordId()[2]);
        Assert.AreEqual('COL RABVT Rec: V2', S, 'element');
    end;

    // Expect: COL RABVT Rec: V2
    [Test]
    procedure RecordId_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedRecordId();
        S := Format(P.ByCopyRecordId()[2]);
        Assert.AreEqual('COL RABVT Rec: V2', S, 'element');
    end;

    // Expect: {"k":"v2"}
    [Test]
    procedure JsonObject_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonObject();
        P.ByExitJsonObject()[2].WriteTo(S);
        Assert.AreEqual('{"k":"v2"}', S, 'element');
    end;

    // Expect: {"k":"v2"}
    [Test]
    procedure JsonObject_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonObject();
        P.ByCopyJsonObject()[2].WriteTo(S);
        Assert.AreEqual('{"k":"v2"}', S, 'element');
    end;

    // Expect: ["v2"]
    [Test]
    procedure JsonArray_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonArray();
        P.ByExitJsonArray()[2].WriteTo(S);
        Assert.AreEqual('["v2"]', S, 'element');
    end;

    // Expect: ["v2"]
    [Test]
    procedure JsonArray_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonArray();
        P.ByCopyJsonArray()[2].WriteTo(S);
        Assert.AreEqual('["v2"]', S, 'element');
    end;

    // Expect: {"k":"v2"}
    [Test]
    procedure JsonToken_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonToken();
        P.ByExitJsonToken()[2].WriteTo(S);
        Assert.AreEqual('{"k":"v2"}', S, 'element');
    end;

    // Expect: {"k":"v2"}
    [Test]
    procedure JsonToken_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonToken();
        P.ByCopyJsonToken()[2].WriteTo(S);
        Assert.AreEqual('{"k":"v2"}', S, 'element');
    end;

    // Expect: "v2"
    [Test]
    procedure JsonValue_ByExit()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonValue();
        P.ByExitJsonValue()[2].WriteTo(S);
        Assert.AreEqual('"v2"', S, 'element');
    end;

    // Expect: "v2"
    [Test]
    procedure JsonValue_ByCopy()
    var
        P: Codeunit "COL RABVT Provider";
        S: Text;
    begin
        P.SeedJsonValue();
        P.ByCopyJsonValue()[2].WriteTo(S);
        Assert.AreEqual('"v2"', S, 'element');
    end;

    // Expect: the source keeps its content
    [Test]
    procedure Json_ReadFromOnCopiedElement()
    var
        P: Codeunit "COL RABVT Provider";
    begin
        P.SeedJsonObject();
        P.Copied()[2].ReadFrom('{"z":1}');
        Assert.AreEqual('{"k":"v2"}', P.SourceText(), 'source');
    end;

    // Expect: the source keeps its content
    [Test]
    procedure Json_ReadFromOnVariableOfCopiedElement()
    var
        P: Codeunit "COL RABVT Provider";
        O: JsonObject;
    begin
        P.SeedJsonObject();
        O := P.Copied()[2];
        O.ReadFrom('{"z":1}');
        Assert.AreEqual('{"k":"v2"}', P.SourceText(), 'source');
    end;

    // Expect: the source shows the added property
    [Test]
    procedure Json_AddOnCopiedElement()
    var
        P: Codeunit "COL RABVT Provider";
    begin
        P.SeedJsonObject();
        P.Copied()[2].Add('a', 1);
        Assert.AreEqual('{"k":"v2","a":1}', P.SourceText(), 'source');
    end;

    // Expect: the copy is not marked
    [Test]
    procedure Rec_CopyArray_MarkNotCopied()
    var
        A: array[2] of Record "COL RABVT Rec";
        B: array[2] of Record "COL RABVT Rec";
    begin
        A[1].DeleteAll();
        A[1].Init();
        A[1].Code := 'A1';
        A[1].Name := 'x';
        A[1].Insert();
        A[1].Mark(true);
        CopyArray(B, A, 1);
        Assert.AreEqual('x', B[1].Name, 'name');
        Assert.IsFalse(B[1].Mark(), 'mark');
    end;

    // Expect: the copy keeps the primary key
    [Test]
    procedure Rec_CopyArray_KeyNotCopied()
    var
        A: array[2] of Record "COL RABVT Rec";
        B: array[2] of Record "COL RABVT Rec";
    begin
        A[1].DeleteAll();
        A[1].Init();
        A[1].Code := 'A1';
        A[1].Name := 'x';
        A[1].Insert();
        A[1].SetCurrentKey(Name);
        CopyArray(B, A, 1);
        Assert.AreEqual('Code', B[1].CurrentKey(), 'key');
    end;

    // Expect: the destination keeps its own filter
    [Test]
    procedure Rec_CopyArray_OwnFilterKept()
    var
        A: array[2] of Record "COL RABVT Rec";
        B: array[2] of Record "COL RABVT Rec";
    begin
        A[1].DeleteAll();
        A[1].Init();
        A[1].Code := 'A1';
        A[1].Name := 'x';
        A[1].Insert();
        B[1].SetRange(Code, 'Q');
        CopyArray(B, A, 1);
        Assert.AreEqual('Code: Q', B[1].GetFilters(), 'filters');
        Assert.AreEqual('x', B[1].Name, 'name');
    end;

    // Expect: a change of the copy does not reach the source
    [Test]
    procedure Rec_CopyArray_Independent()
    var
        A: array[2] of Record "COL RABVT Rec";
        B: array[2] of Record "COL RABVT Rec";
    begin
        A[1].DeleteAll();
        A[1].Init();
        A[1].Code := 'A1';
        A[1].Name := 'x';
        A[1].Insert();
        CopyArray(B, A, 1);
        B[1].Name := 'y';
        Assert.AreEqual('x', A[1].Name, 'name');
    end;

    // Expect: the destination keeps its two temporary rows
    [Test]
    procedure RecTemp_CopyArray_OwnRowsKept()
    var
        A: array[2] of Record "COL RABVT Rec" temporary;
        B: array[2] of Record "COL RABVT Rec" temporary;
    begin
        A[1].DeleteAll();
        A[1].Init();
        A[1].Code := 'A1';
        A[1].Name := 'x';
        A[1].Insert();
        B[1].Code := 'B1';
        B[1].Insert();
        B[1].Code := 'B2';
        B[1].Insert();
        CopyArray(B, A, 1);
        Assert.AreEqual(2, B[1].Count(), 'rows');
    end;
}

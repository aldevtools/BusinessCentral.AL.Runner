// Readers of a row that per-company install code in My Company wrote after it read User Login there. Step 3 flags a
// value only where it reaches a sink (a jump, a TestField operand, a raise, a write to a codeunit global); a value that
// is only read flags nothing (ADR-086, "Step 3 built as the middle path").
table 53150 "RN Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
        field(3; B; Blob) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53151 "RN Buf"
{
    TableType = Temporary;
    fields
    {
        field(1; K; Integer) { }
        field(2; B; Blob) { }
        field(3; W; Text[100])
        {
            trigger OnValidate()
            begin
                if W = 'row' then
                    exit;
            end;
        }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53152 "RN Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RN Row";
        OutS: OutStream;
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        R.B.CreateOutStream(OutS);
        OutS.WriteText(Answer);
        if R.Insert() then;
    end;
}

codeunit 53153 "RN State"
{
    SingleInstance = true;

    var
        Held: Text;
        Armed: Boolean;

    procedure Hold(T: Text)
    begin
        Held := T;
    end;

    procedure Arm(On: Boolean)
    begin
        Armed := On;
    end;

    procedure IsArmed(): Boolean
    begin
        exit(Armed);
    end;

    procedure GetHeld(): Text
    begin
        exit(Held);
    end;
}

codeunit 53156 "RN Events"
{
    [IntegrationEvent(false, false)]
    procedure OnNone(var Buf: Record "RN Buf")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnTwo(T: Text; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnOmit(A: Text; B: Text; var Res: Text)
    begin
    end;
}

codeunit 53157 "RN Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RN Events", 'OnTwo', '', false, false)]
    local procedure TwoFirst(T: Text; var IsHandled: Boolean)
    begin
        IsHandled := T <> '';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RN Events", 'OnTwo', '', false, false)]
    local procedure TwoSecond(T: Text)
    var
        N: Integer;
    begin
        N := 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RN Events", 'OnOmit', '', false, false)]
    local procedure OmitA(B: Text; var Res: Text)
    begin
        Res := B;
    end;
}

interface "RN Iface"
{
    procedure Name(): Text;
}

enum 53158 "RN Kind" implements "RN Iface"
{
    value(0; A) { Implementation = "RN Iface" = "RN Impl A"; }
    value(1; B) { Implementation = "RN Iface" = "RN Impl B"; }
}

codeunit 53159 "RN Impl A" implements "RN Iface"
{
    procedure Name(): Text
    begin
        exit('A');
    end;
}

codeunit 53160 "RN Impl B" implements "RN Iface"
{
    procedure Name(): Text
    begin
        exit('B');
    end;
}

codeunit 53154 "RN Trigger Setup"
{
    // Answers all-false from the marked row without a jump on it (the known Global Triggers gap: globaltriggers.rs take).
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        State: Codeunit "RN State";
        R: Record "RN Row";
    begin
        if not State.IsArmed() then
            exit;
        if TableId <> Database::"RN Buf" then
            exit;
        R.ChangeCompany('My Company');
        R.Get('M');
        OnDatabaseInsert := R.V = 'never';
    end;
}

codeunit 53155 "RN Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RN Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // The marked value is read and copied into a local, and reaches no sink.
    [Test]
    procedure Reach_ReadOnly()
    var
        R: Record "RN Row";
        T: Text;
    begin
        Open(R);
        T := R.V;
    end;

    // The marked value decides a conditional jump.
    [Test]
    procedure Reach_Jump()
    var
        R: Record "RN Row";
    begin
        Open(R);
        if R.V = 'row' then
            exit;
    end;

    // The marked value is an operand of TestField.
    [Test]
    procedure Reach_TestField()
    var
        R: Record "RN Row";
    begin
        Open(R);
        R.TestField(V);
    end;

    // The marked value is an operand of an instruction that raises.
    [Test]
    procedure Reach_Raise()
    var
        R: Record "RN Row";
    begin
        Open(R);
        asserterror Error(R.V);
    end;

    // The marked value is written to a codeunit global of the app under test: followed, not a sink (only a base or
    // extension global is).
    [Test]
    procedure Reach_BaseGlobalWrite()
    var
        R: Record "RN Row";
        State: Codeunit "RN State";
    begin
        Open(R);
        State.Hold(R.V);
    end;

    // A foreach over a list that holds the marked value.
    [Test]
    procedure Reach_ForeachList()
    var
        R: Record "RN Row";
        L: List of [Text];
        T: Text;
    begin
        Open(R);
        L.Add(R.V);
        foreach T in L do;
    end;

    // OutStream write of the marked value into a Blob, InStream read back, then a jump on it.
    [Test]
    procedure Reach_StreamBlob_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // The same stream transfer without a jump on the text read back.
    [Test]
    procedure Reach_StreamBlob_ReadOnly()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf.B.CreateInStream(InS);
        InS.ReadText(T);
    end;

    // A Blob assignment copies the marked content; a jump on the copy's text.
    [Test]
    procedure Reach_BlobCopy_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        Buf2: Record "RN Buf";
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Open(R);
        Buf.B.CreateOutStream(OutS);
        OutS.WriteText(R.V);
        Buf2.B := Buf.B;
        Buf2.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // CalcFields loads the Blob the install code wrote; a jump on its text.
    [Test]
    procedure Reach_CalcFieldsLoad_Jump()
    var
        R: Record "RN Row";
        InS: InStream;
        T: Text;
    begin
        Open(R);
        R.CalcFields(B);
        R.B.CreateInStream(InS);
        InS.ReadText(T);
        if T = 'row' then
            exit;
    end;

    // CalcFields loads the Blob; its text is read and reaches no sink.
    [Test]
    procedure Reach_CalcFieldsLoad_ReadOnly()
    var
        R: Record "RN Row";
        InS: InStream;
        T: Text;
    begin
        Open(R);
        R.CalcFields(B);
        R.B.CreateInStream(InS);
        InS.ReadText(T);
    end;

    // A publisher with no subscriber, then a builtin that runs a trigger: the trigger jumps on the marked field value.
    [Test]
    procedure Reach_Publisher_NoSubscriber_ThenTrigger()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        Events: Codeunit "RN Events";
    begin
        Open(R);
        Events.OnNone(Buf);
        Buf.Validate(W, R.V);
    end;

    // Two subscribers; one sets the var argument from the marked value; the caller jumps on it.
    [Test]
    procedure Reach_Publisher_TwoSubscribers_VarArg()
    var
        R: Record "RN Row";
        Events: Codeunit "RN Events";
        IsHandled: Boolean;
    begin
        Open(R);
        Events.OnTwo(R.V, IsHandled);
        if IsHandled then
            exit;
    end;

    // The subscriber binds B and Res by name and leaves out A; the caller jumps on Res.
    [Test]
    procedure Reach_Publisher_SubscriberOmitsParam()
    var
        R: Record "RN Row";
        Events: Codeunit "RN Events";
        Res: Text;
    begin
        Open(R);
        Events.OnOmit('x', R.V, Res);
        if Res = 'row' then
            exit;
    end;

    // A FieldRef write through a RecordRef over a record; the jump reads the record.
    [Test]
    procedure Reach_FieldRefAlias_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Open(R);
        RecRef.GetTable(Buf);
        FRef := RecRef.Field(3);
        FRef.Value := R.V;
        if Buf.W = 'row' then
            exit;
    end;

    // The record is written after GetTable; the jump reads it through the RecordRef.
    [Test]
    procedure Reach_RecordRefGetTable_Jump()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Open(R);
        RecRef.GetTable(Buf);
        Buf.W := R.V;
        FRef := RecRef.Field(3);
        if Format(FRef.Value) = 'row' then
            exit;
    end;

    // Two JsonObject variables share one object; the jump reads the copy.
    [Test]
    procedure Reach_JsonAlias_Jump()
    var
        R: Record "RN Row";
        J1: JsonObject;
        J2: JsonObject;
        Tok: JsonToken;
    begin
        Open(R);
        J2 := J1;
        J1.Add('k', R.V);
        J2.Get('k', Tok);
        if Tok.AsValue().AsText() = 'row' then
            exit;
    end;

    local procedure Fill(L: List of [Text]; T: Text)
    begin
        L.Add(T);
    end;

    // A list passed by value to a procedure that adds the marked value; the caller jumps on the element.
    [Test]
    procedure Reach_ListByValueToProc_Jump()
    var
        R: Record "RN Row";
        L: List of [Text];
    begin
        Open(R);
        Fill(L, R.V);
        if L.Get(1) = 'row' then
            exit;
    end;

    // An array element read through an index computed from the marked value.
    [Test]
    procedure Reach_ArrayIndexRead_Jump()
    var
        R: Record "RN Row";
        Arr: array[10] of Text;
        I: Integer;
        X: Text;
    begin
        Open(R);
        I := StrLen(R.V);
        X := Arr[I];
        if X = '' then
            exit;
    end;

    // An array element written through a marked index, read back through a constant index.
    [Test]
    procedure Reach_ArrayIndexWrite_Jump()
    var
        R: Record "RN Row";
        Arr: array[10] of Text;
        I: Integer;
    begin
        Open(R);
        I := StrLen(R.V);
        Arr[I] := 'b';
        if Arr[3] = 'b' then
            exit;
    end;

    // The marked value picks the implementation; the callee returns a constant; the jump reads the result.
    [Test]
    procedure Reach_InterfaceDispatch_Jump()
    var
        R: Record "RN Row";
        Kind: Enum "RN Kind";
        Iface: Interface "RN Iface";
    begin
        Open(R);
        Kind := Enum::"RN Kind".FromInteger(StrLen(R.V) mod 2);
        Iface := Kind;
        if Iface.Name() = 'A' then
            exit;
    end;

    // Statement-form Get on a marked key finds the row.
    [Test]
    procedure Reach_GetStatement_Found()
    var
        R: Record "RN Row";
        Other: Record "RN Row";
    begin
        Open(R);
        Other.K := 'ROW';
        Other.Insert();
        Other.K := 'NO ROW';
        Other.Insert();
        Other.Get(R.V);
    end;

    // Statement-form Evaluate of a marked text succeeds.
    [Test]
    procedure Reach_EvaluateStatement_Ok()
    var
        R: Record "RN Row";
        I: Integer;
    begin
        Open(R);
        Evaluate(I, Format(StrLen(R.V)));
    end;

    // An integer division by a marked value that does not raise.
    [Test]
    procedure Reach_DivByMarked_NoRaise()
    var
        R: Record "RN Row";
        I: Integer;
    begin
        Open(R);
        I := 10 div StrLen(R.V);
    end;

    // A marked text assigned to a Text variable with a length: the length check decides whether it raises.
    [Test]
    procedure Reach_TextFitLocal_NoRaise()
    var
        R: Record "RN Row";
        T: Text[10];
    begin
        Open(R);
        T := R.V;
    end;

    // A marked text stored in a Text[100] record field: the field's length check decides whether it raises.
    [Test]
    procedure Reach_FieldFit_NoRaise()
    var
        R: Record "RN Row";
        S: Record "RN Row";
    begin
        Open(R);
        S.V := R.V;
    end;

    // A marked text validated into a Text[100] field: the field's length check decides whether it raises.
    [Test]
    procedure Reach_ValidateFit_NoRaise()
    var
        R: Record "RN Row";
        S: Record "RN Row";
    begin
        Open(R);
        S.Validate(V, R.V);
    end;

    // A marked text validated through a FieldRef into a Text[100] field: the length check decides whether it raises.
    [Test]
    procedure Reach_FieldRefValidateFit_NoRaise()
    var
        R: Record "RN Row";
        Buf: Record "RN Buf";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Open(R);
        RecRef.GetTable(Buf);
        FRef := RecRef.Field(3);
        FRef.Validate(R.V);
    end;

    // Validate without a value on a record whose field holds no marked value: nothing is fitted, the test stays clean.
    [Test]
    procedure Reach_ValidateNoValue_Clean()
    var
        R: Record "RN Row";
        S: Record "RN Row";
    begin
        Open(R);
        S.V := 'row';
        S.Validate(V);
    end;

    [TryFunction]
    local procedure TryTake(T: Text)
    begin
    end;

    local procedure Boom(T: Text): Text
    begin
        Error('boom');
    end;

    // An argument of a TryFunction call raises in a procedure handed the marked value; the call answers false.
    [Test]
    procedure Reach_TryArgs_CalleeRaises()
    var
        R: Record "RN Row";
        Ok: Boolean;
    begin
        Open(R);
        Ok := TryTake(Boom(R.V));
    end;

    // A Global Triggers setup answer computed from the marked value enables no trigger: the known gap drops its marks.
    [Test]
    procedure Reach_GlobalTriggers_AllFalse()
    var
        State: Codeunit "RN State";
        Buf: Record "RN Buf";
    begin
        State.Arm(true);
        Buf.K := 1;
        Buf.Insert();
        State.Arm(false);
    end;
}

// Globals that keep their value from one test to the next: the test codeunit's own, and a SingleInstance codeunit's.
// Their own test codeunit, so the held value reaches no test of "RN Tests".
codeunit 53161 "RN Global Tests"
{
    Subtype = Test;

    var
        GlobalV: Text;

    local procedure Open(var R: Record "RN Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    // A global of the SingleInstance codeunit gets the marked value in one test; the next test jumps on it.
    [Test]
    procedure Reach_SingleInstanceGlobal_SetInFirstTest()
    var
        R: Record "RN Row";
        State: Codeunit "RN State";
    begin
        Open(R);
        State.Hold(R.V);
    end;

    [Test]
    procedure Reach_SingleInstanceGlobal_ReadInSecondTest()
    var
        State: Codeunit "RN State";
    begin
        if State.GetHeld() = 'row' then
            exit;
    end;

    // The same pair through a global of the test codeunit.
    [Test]
    procedure Reach_TestCodeunitGlobal_SetInFirstTest()
    var
        R: Record "RN Row";
    begin
        Open(R);
        GlobalV := R.V;
    end;

    [Test]
    procedure Reach_TestCodeunitGlobal_ReadInSecondTest()
    begin
        if GlobalV = 'row' then
            exit;
    end;
}

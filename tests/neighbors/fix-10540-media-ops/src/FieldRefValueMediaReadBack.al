// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/fieldref/fieldref-value-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); self-contained objects 75853 - 75855
// Probe: runner issue 10540, round 2 (review findings H1, H7, H8, M1). FieldRefValueMediaZeroGuid.al measures what is assigned to a Media or
//        MediaSet field through FieldRef.Value. This file measures the other direction and the neighbours:
//        (H1) what FieldRef.Value of a Media and of a MediaSet field gives when it is read into a Text, a Code[50] and a Guid variable,
//        compared with a Guid and with a Text (both orders, = and <>), formatted, copied into a Text, a Code and a Guid field and into
//        another Media / MediaSet field (FieldRef.Value := and FieldRef.Validate), for a held media (imported), an empty field and an
//        id nobody holds;
//        (M1) a Media value kept in a Variant (Variant := Rec.Pic and Variant := FieldRef.Value) assigned to a Guid variable;
//        (H7) which Text forms a Media / MediaSet field accepts through FieldRef.Value := and Validate: blanks around the GUID, blanks
//        only, parentheses, one brace, lower case, 32 digits without hyphens, a Code[50] value;
//        (H8) what a Media field that holds an id nobody holds (a random GUID assigned through a FieldRef) shows: HasValue, ExportStream
//        (answer and length), Tenant Media row, FindOrphans, after Modify and Get.
//        Every case runs in its own Codeunit.Run, so the error BC raises (if any) is observed and the test goes on.
//        Media ids are GUIDs and are never printed: relations only (equal to the field's own id, equal to the assigned id).
// Facts: see the Expect lines. BC 27.5, 28.5 and 29.0 measured the same except one text: a Media or MediaSet converted to a Guid or to the other kind fails on 27 with "Invalid Conversion. Source: NavMedia, Destination: NavGuid." (code Argument) and on 28 and later with `The value "{id}" can't be evaluated into type GUID.` (code Evaluate:Argument); the tests guard it with #if BC28PLUS.
// BC versions: 27, 28, 29

table 75853 "LT MR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Pic2; Media) { }
        field(5; Pics2; MediaSet) { }
        field(6; TextF; Text[50]) { }
        field(7; CodeF; Code[50]) { }
        field(8; GuidF; Guid) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 75854 "LT MR Step"
{
    var
        Target: Text;
        State: Text;
        Op: Text;
        Input: Text;
        Result: Text;
        Assigned: Guid;
        Expected: Guid;

    procedure SetStep(NewTarget: Text; NewState: Text; NewOp: Text)
    begin
        Target := NewTarget;
        State := NewState;
        Op := NewOp;
        Input := '';
        Result := '';
        Clear(Assigned);
    end;

    procedure SetInput(NewInput: Text; NewAssigned: Guid)
    begin
        Input := NewInput;
        Assigned := NewAssigned;
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    local procedure TextStream(var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('mr content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    local procedure TargetNo(): Integer
    var
        Row: Record "LT MR Row";
    begin
        if Target = 'pic' then
            exit(Row.FieldNo(Pic));
        exit(Row.FieldNo(Pics));
    end;

    local procedure OwnId(var Row: Record "LT MR Row"): Guid
    begin
        if Target = 'pic' then
            exit(Row.Pic.MediaId());
        exit(Row.Pics.MediaId());
    end;

    // Facts of a text read: its length and whether it equals the braced text of the field's own id.
    local procedure Facts(Value: Text): Text
    begin
        exit('len=' + Format(StrLen(Value)) + ' eq own=' + Format(Value = Format(Expected)));
    end;

    local procedure Describe(var Row: Record "LT MR Row"): Text
    begin
        if Target = 'pic' then
            exit('hv=' + Format(Row.Pic.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic.MediaId())) + ' eq assigned=' + Format(Row.Pic.MediaId() = Assigned));
        exit('count=' + Format(Row.Pics.Count()) + ' null=' + Format(IsNullGuid(Row.Pics.MediaId())) + ' eq assigned=' + Format(Row.Pics.MediaId() = Assigned));
    end;

    local procedure Prepare(var Row: Record "LT MR Row"; var RecRef: RecordRef)
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        if State = 'held' then
            if Target = 'pic' then begin
                TextStream(TempBlob, InS);
                Row.Pic.ImportStream(InS, 'd');
            end else begin
                TextStream(TempBlob, InS);
                Row.Pics.ImportStream(InS, 'a');
                TextStream(TempBlob, InS);
                Row.Pics.ImportStream(InS, 'b');
            end;
        Row.Modify();
        RecRef.GetTable(Row);
        if State = 'unheld' then begin
            // An id nobody holds: assigned through a FieldRef. Op 'form' tests assign their own value and use state 'null'.
            Assigned := CreateGuid();
            FR := RecRef.Field(TargetNo());
            FR.Value := Assigned;
            RecRef.Modify();
            RecRef.SetTable(Row);
            RecRef.GetTable(Row);
        end;
        Expected := OwnId(Row);
    end;

    local procedure ExportFacts(var Row: Record "LT MR Row"): Text
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        Answer: Boolean;
    begin
        TempBlob.CreateOutStream(OutS);
        Answer := Row.Pic.ExportStream(OutS);
        exit('export=' + Format(Answer) + ' len=' + Format(TempBlob.Length()));
    end;

    local procedure TmRow(): Text
    var
        TM: Record "Tenant Media";
    begin
        exit('tm row=' + Format(TM.Get(Expected)));
    end;

    trigger OnRun()
    var
        Row: Record "LT MR Row";
        RecRef: RecordRef;
        RecRef2: RecordRef;
        FR: FieldRef;
        FR2: FieldRef;
        FRT: FieldRef;
        FRC: FieldRef;
        FRG: FieldRef;
        FRM: FieldRef;
        T: Text;
        C: Code[50];
        G: Guid;
        Other: Guid;
        V: Variant;
        InputCode: Code[50];
    begin
        Prepare(Row, RecRef);
        FR := RecRef.Field(TargetNo());
        Other := CreateGuid();
        case Op of
            // ---- H1: reads
            'rd text':
                begin
                    T := FR.Value;
                    Result := Facts(T);
                end;
            'rd code':
                begin
                    C := FR.Value;
                    Result := Facts(C);
                end;
            'rd guid':
                begin
                    G := FR.Value;
                    Result := 'null=' + Format(IsNullGuid(G)) + ' eq own=' + Format(G = Expected);
                end;
            'rd format':
                Result := Facts(Format(FR.Value));
            'rd format 0,4':
                Result := 'eq own=' + Format(Format(FR.Value, 0, 4) = Format(Expected, 0, 4)) + ' len=' + Format(StrLen(Format(FR.Value, 0, 4)));
            // FieldRef.Value (Joker) cannot be compared with a Guid, a Text or a Code, and a Variant holding it cannot either (AL0175,
            // must-not-compile case); two Jokers can be compared.
            'cmp joker same field':
                begin
                    RecRef2.GetTable(Row);
                    FR2 := RecRef2.Field(TargetNo());
                    Result := Format(FR.Value = FR2.Value) + '|' + Format(FR.Value <> FR2.Value);
                end;
            'cmp joker other field':
                begin
                    RecRef2.GetTable(Row);
                    if Target = 'pic' then
                        FR2 := RecRef2.Field(Row.FieldNo(Pic2))
                    else
                        FR2 := RecRef2.Field(Row.FieldNo(Pics2));
                    Result := Format(FR.Value = FR2.Value) + '|' + Format(FR.Value <> FR2.Value);
                end;
            'cmp joker text field':
                begin
                    FRT := RecRef.Field(Row.FieldNo(TextF));
                    FRT.Value := Format(Expected);
                    Result := Format(FR.Value = FRT.Value) + '|' + Format(FR.Value <> FRT.Value);
                end;
            'cmp joker guid field':
                begin
                    FRG := RecRef.Field(Row.FieldNo(GuidF));
                    FRG.Value := Expected;
                    Result := Format(FR.Value = FRG.Value) + '|' + Format(FR.Value <> FRG.Value);
                end;
            // ---- M1 and the Variant answers
            'var fr facts':
                begin
                    V := FR.Value;
                    Result := 'isguid=' + Format(V.IsGuid()) + ' istext=' + Format(V.IsText()) + ' iscode=' + Format(V.IsCode()) + ' ' + Facts(Format(V));
                end;
            'var fr guid':
                begin
                    V := FR.Value;
                    G := V;
                    Result := 'null=' + Format(IsNullGuid(G)) + ' eq own=' + Format(G = Expected);
                end;
            'var rec facts':
                begin
                    if Target = 'pic' then
                        V := Row.Pic
                    else
                        V := Row.Pics;
                    Result := 'isguid=' + Format(V.IsGuid()) + ' istext=' + Format(V.IsText()) + ' iscode=' + Format(V.IsCode()) + ' ' + Facts(Format(V));
                end;
            'var rec guid':
                begin
                    if Target = 'pic' then
                        V := Row.Pic
                    else
                        V := Row.Pics;
                    G := V;
                    Result := 'null=' + Format(IsNullGuid(G)) + ' eq own=' + Format(G = Expected);
                end;
            // ---- H1: copies into fields
            'fld text':
                begin
                    FRT := RecRef.Field(Row.FieldNo(TextF));
                    FRT.Value := FR.Value;
                    RecRef.SetTable(Row);
                    Result := Facts(Row.TextF);
                end;
            'fld code':
                begin
                    FRC := RecRef.Field(Row.FieldNo(CodeF));
                    FRC.Value := FR.Value;
                    RecRef.SetTable(Row);
                    Result := Facts(Row.CodeF);
                end;
            'fld guid':
                begin
                    FRG := RecRef.Field(Row.FieldNo(GuidF));
                    FRG.Value := FR.Value;
                    RecRef.SetTable(Row);
                    Result := 'null=' + Format(IsNullGuid(Row.GuidF)) + ' eq own=' + Format(Row.GuidF = Expected);
                end;
            'val text':
                begin
                    FRT := RecRef.Field(Row.FieldNo(TextF));
                    FRT.Validate(FR.Value);
                    RecRef.SetTable(Row);
                    Result := Facts(Row.TextF);
                end;
            'val code':
                begin
                    FRC := RecRef.Field(Row.FieldNo(CodeF));
                    FRC.Validate(FR.Value);
                    RecRef.SetTable(Row);
                    Result := Facts(Row.CodeF);
                end;
            'val guid':
                begin
                    FRG := RecRef.Field(Row.FieldNo(GuidF));
                    FRG.Validate(FR.Value);
                    RecRef.SetTable(Row);
                    Result := 'null=' + Format(IsNullGuid(Row.GuidF)) + ' eq own=' + Format(Row.GuidF = Expected);
                end;
            'fld text modify get':
                begin
                    FRT := RecRef.Field(Row.FieldNo(TextF));
                    FRT.Value := FR.Value;
                    RecRef.Modify();
                    Clear(Row);
                    Row.Get(1);
                    Result := Facts(Row.TextF);
                end;
            'fld guid modify get':
                begin
                    FRG := RecRef.Field(Row.FieldNo(GuidF));
                    FRG.Value := FR.Value;
                    RecRef.Modify();
                    Clear(Row);
                    Row.Get(1);
                    Result := 'null=' + Format(IsNullGuid(Row.GuidF)) + ' eq own=' + Format(Row.GuidF = Expected);
                end;
            // A second field of the same kind and one of the other kind.
            'fld same kind':
                begin
                    if Target = 'pic' then
                        FRM := RecRef.Field(Row.FieldNo(Pic2))
                    else
                        FRM := RecRef.Field(Row.FieldNo(Pics2));
                    FRM.Value := FR.Value;
                    RecRef.SetTable(Row);
                    if Target = 'pic' then
                        Result := 'hv=' + Format(Row.Pic2.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic2.MediaId())) + ' eq own=' + Format(Row.Pic2.MediaId() = Expected)
                    else
                        Result := 'count=' + Format(Row.Pics2.Count()) + ' null=' + Format(IsNullGuid(Row.Pics2.MediaId())) + ' eq own=' + Format(Row.Pics2.MediaId() = Expected);
                end;
            'val same kind':
                begin
                    if Target = 'pic' then
                        FRM := RecRef.Field(Row.FieldNo(Pic2))
                    else
                        FRM := RecRef.Field(Row.FieldNo(Pics2));
                    FRM.Validate(FR.Value);
                    RecRef.SetTable(Row);
                    if Target = 'pic' then
                        Result := 'hv=' + Format(Row.Pic2.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic2.MediaId())) + ' eq own=' + Format(Row.Pic2.MediaId() = Expected)
                    else
                        Result := 'count=' + Format(Row.Pics2.Count()) + ' null=' + Format(IsNullGuid(Row.Pics2.MediaId())) + ' eq own=' + Format(Row.Pics2.MediaId() = Expected);
                end;
            'fld other kind':
                begin
                    if Target = 'pic' then
                        FRM := RecRef.Field(Row.FieldNo(Pics2))
                    else
                        FRM := RecRef.Field(Row.FieldNo(Pic2));
                    FRM.Value := FR.Value;
                    RecRef.SetTable(Row);
                    if Target = 'pic' then
                        Result := 'count=' + Format(Row.Pics2.Count()) + ' null=' + Format(IsNullGuid(Row.Pics2.MediaId())) + ' eq own=' + Format(Row.Pics2.MediaId() = Expected)
                    else
                        Result := 'hv=' + Format(Row.Pic2.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic2.MediaId())) + ' eq own=' + Format(Row.Pic2.MediaId() = Expected);
                end;
            // ---- H7: text forms. Input comes from SetInput, Assigned is the GUID inside it (or null).
            'form assign text':
                begin
                    FR.Value := Input;
                    RecRef.SetTable(Row);
                    Result := Describe(Row);
                end;
            'form validate text':
                begin
                    FR.Validate(Input);
                    RecRef.SetTable(Row);
                    Result := Describe(Row);
                end;
            'form assign code':
                begin
                    InputCode := CopyStr(Input, 1, MaxStrLen(InputCode));
                    FR.Value := InputCode;
                    RecRef.SetTable(Row);
                    Result := Describe(Row);
                end;
            'form validate code':
                begin
                    InputCode := CopyStr(Input, 1, MaxStrLen(InputCode));
                    FR.Validate(InputCode);
                    RecRef.SetTable(Row);
                    Result := Describe(Row);
                end;
            // ---- H8: an id nobody holds (state 'unheld')
            'unheld describe':
                Result := 'hv=' + Format(Row.Pic.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic.MediaId())) + ' eq assigned=' + Format(Row.Pic.MediaId() = Assigned) + ' / ' + TmRow();
            'unheld export':
                Result := ExportFacts(Row);
            'unheld export after modify get':
                begin
                    Row.Modify();
                    Clear(Row);
                    Row.Get(1);
                    Result := 'hv=' + Format(Row.Pic.HasValue()) + ' / ' + ExportFacts(Row);
                end;
            'unheld orphans':
                Result := 'in orphans=' + Format(Media.FindOrphans().Contains(Assigned));
            'unheld set describe':
                Result := 'count=' + Format(Row.Pics.Count()) + ' null=' + Format(IsNullGuid(Row.Pics.MediaId())) + ' eq assigned=' + Format(Row.Pics.MediaId() = Assigned) + ' / ' + TmRow();
            'unheld set item':
                Result := 'item(1) null=' + Format(IsNullGuid(Row.Pics.Item(1)));
            'unheld set orphans':
                Result := 'in orphans=' + Format(MediaSet.FindOrphans().Contains(Assigned));
            'unheld set remove':
                Result := 'remove=' + Format(Row.Pics.Remove(Other));
            'unheld set insert':
                Result := 'insert=' + Format(Row.Pics.Insert(Other));
            'unheld clear modify':
                begin
                    Clear(Row.Pic);
                    Row.Modify();
                    Result := 'hv=' + Format(Row.Pic.HasValue()) + ' null=' + Format(IsNullGuid(Row.Pic.MediaId()));
                end;
            'unheld delete row':
                begin
                    Row.Delete();
                    Result := 'deleted / ' + TmRow();
                end;
        end;
    end;
}

codeunit 75855 "LT FieldRef Media Read Back"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Run(Name: Text; var StepCu: Codeunit "LT MR Step")
    begin
        ClearLastError();
        if StepCu.Run() then
            Observer.Observe(Name, 'ok: ' + StepCu.GetResult())
        else
            Observer.Observe(Name, 'error: ' + ScrubGuid(GetLastErrorText()) + ' | ' + GetLastErrorCode());
    end;

    // BC 28 and later put the random id of the row into the text of a failed conversion: the id is replaced by '{id}'.
    local procedure ScrubGuid(Message: Text): Text
    var
        StartPos: Integer;
    begin
        StartPos := StrPos(Message, '{');
        if (StartPos > 0) and (StrLen(Message) >= StartPos + 37) then
            if CopyStr(Message, StartPos + 37, 1) = '}' then
                exit(CopyStr(Message, 1, StartPos) + 'id' + CopyStr(Message, StartPos + 37));
        exit(Message);
    end;

    local procedure One(Target: Text; State: Text; Op: Text)
    var
        StepCu: Codeunit "LT MR Step";
    begin
        StepCu.SetStep(Target, State, Op);
        Run(Op, StepCu);
    end;

    local procedure Reads(Target: Text; State: Text)
    begin
        One(Target, State, 'rd text');
        One(Target, State, 'rd code');
        One(Target, State, 'rd guid');
        One(Target, State, 'rd format');
        One(Target, State, 'rd format 0,4');
        One(Target, State, 'cmp joker same field');
        One(Target, State, 'cmp joker other field');
        One(Target, State, 'cmp joker text field');
        One(Target, State, 'cmp joker guid field');
        One(Target, State, 'var fr facts');
        One(Target, State, 'var fr guid');
        One(Target, State, 'var rec facts');
        One(Target, State, 'var rec guid');
    end;

    local procedure Copies(Target: Text; State: Text)
    begin
        One(Target, State, 'fld text');
        One(Target, State, 'fld code');
        One(Target, State, 'fld guid');
        One(Target, State, 'val text');
        One(Target, State, 'val code');
        One(Target, State, 'val guid');
        One(Target, State, 'fld text modify get');
        One(Target, State, 'fld guid modify get');
        One(Target, State, 'fld same kind');
        One(Target, State, 'val same kind');
        One(Target, State, 'fld other kind');
    end;

    [Test]
    procedure Media_Held_Reads()
    begin
        Clear(Observer);
        Reads('pic', 'held');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=No eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''Media''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: No|Yes');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMedia with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMedia with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Null_Reads()
    begin
        Clear(Observer);
        Reads('pic', 'null');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=Yes eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''Media''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: Yes|No');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMedia with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMedia with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Unheld_Reads()
    begin
        Clear(Observer);
        Reads('pic', 'unheld');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=No eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''Media''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: No|Yes');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMedia with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMedia with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Held_Reads()
    begin
        Clear(Observer);
        Reads('pics', 'held');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=No eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''MediaSet''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: No|Yes');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMediaSet with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMediaSet with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Null_Reads()
    begin
        Clear(Observer);
        Reads('pics', 'null');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=Yes eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''MediaSet''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: Yes|No');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMediaSet with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMediaSet with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Unheld_Reads()
    begin
        Clear(Observer);
        Reads('pics', 'unheld');
        Observer.Expect('rd text', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd code', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd guid', 'ok: null=No eq own=Yes');
        Observer.Expect('rd format', 'ok: len=38 eq own=Yes');
        Observer.Expect('rd format 0,4', 'error: Standard format number 4 does not exist for the type ''MediaSet''. | InvalidStandardFormat');
        Observer.Expect('cmp joker same field', 'ok: Yes|No');
        Observer.Expect('cmp joker other field', 'ok: No|Yes');
        Observer.Expect('cmp joker text field', 'error: Unable to compare operands of type NavMediaSet with NavText. | InvalidComparison');
        Observer.Expect('cmp joker guid field', 'error: Unable to compare operands of type NavMediaSet with NavGuid. | InvalidComparison');
        Observer.Expect('var fr facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var fr guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Expect('var rec facts', 'ok: isguid=No istext=No iscode=No len=38 eq own=Yes');
        Observer.Expect('var rec guid', 'error: The expression Variant cannot be type-converted to a GUID value. | TypeConversion');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Held_Copies()
    begin
        Clear(Observer);
        Copies('pic', 'held');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: hv=Yes null=No eq own=Yes');
        Observer.Expect('val same kind', 'ok: hv=Yes null=No eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type MediaSet. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMedia, Destination: NavMediaSet. | Argument');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Media_Null_Copies()
    begin
        Clear(Observer);
        Copies('pic', 'null');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: hv=No null=Yes eq own=Yes');
        Observer.Expect('val same kind', 'ok: hv=No null=Yes eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type MediaSet. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMedia, Destination: NavMediaSet. | Argument');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Media_Unheld_Copies()
    begin
        Clear(Observer);
        Copies('pic', 'unheld');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMedia, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: hv=No null=No eq own=Yes');
        Observer.Expect('val same kind', 'ok: hv=No null=No eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type MediaSet. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMedia, Destination: NavMediaSet. | Argument');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Held_Copies()
    begin
        Clear(Observer);
        Copies('pics', 'held');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: count=2 null=No eq own=Yes');
        Observer.Expect('val same kind', 'ok: count=2 null=No eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type Media. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavMedia. | Argument');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Null_Copies()
    begin
        Clear(Observer);
        Copies('pics', 'null');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: count=0 null=Yes eq own=Yes');
        Observer.Expect('val same kind', 'ok: count=0 null=Yes eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type Media. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavMedia. | Argument');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Unheld_Copies()
    begin
        Clear(Observer);
        Copies('pics', 'unheld');
        Observer.Expect('fld text', 'ok: len=38 eq own=Yes');
        Observer.Expect('fld code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('val text', 'ok: len=38 eq own=Yes');
        Observer.Expect('val code', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('val guid', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('val guid', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld text modify get', 'ok: len=38 eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld guid modify get', 'error: The value "{id}" can''t be evaluated into type GUID. | Evaluate:Argument');
#else
        Observer.Expect('fld guid modify get', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavGuid. | Argument');
#endif
        Observer.Expect('fld same kind', 'ok: count=0 null=No eq own=Yes');
        Observer.Expect('val same kind', 'ok: count=0 null=No eq own=Yes');
#if BC28PLUS
        Observer.Expect('fld other kind', 'error: The value "{id}" can''t be evaluated into type Media. | Evaluate:Argument');
#else
        Observer.Expect('fld other kind', 'error: Invalid Conversion. Source: NavMediaSet, Destination: NavMedia. | Argument');
#endif
        Observer.Verify();
    end;

    // ---- H7: text forms
    local procedure Form(Target: Text; Op: Text; Name: Text; Input: Text; Assigned: Guid)
    var
        StepCu: Codeunit "LT MR Step";
    begin
        StepCu.SetStep(Target, 'null', Op);
        StepCu.SetInput(Input, Assigned);
        Run(Name, StepCu);
    end;

    local procedure Forms(Target: Text; Op: Text)
    var
        G: Guid;
        Zero: Guid;
        Braced: Text;
        Plain: Text;
        ZeroBraced: Text;
    begin
        G := CreateGuid();
        Braced := Format(G);
        Plain := Format(G, 0, 4);
        ZeroBraced := Format(Zero);
        Form(Target, Op, 'braced', Braced, G);
        Form(Target, Op, 'plain', Plain, G);
        Form(Target, Op, 'blank before braced', ' ' + Braced, G);
        Form(Target, Op, 'blank after braced', Braced + ' ', G);
        Form(Target, Op, 'blanks around braced', '  ' + Braced + '  ', G);
        Form(Target, Op, 'blanks around plain', ' ' + Plain + ' ', G);
        Form(Target, Op, 'blanks only', '   ', Zero);
        Form(Target, Op, 'parentheses plain', '(' + Plain + ')', G);
        Form(Target, Op, 'parentheses inside braces', '{(' + Plain + ')}', G);
        Form(Target, Op, 'opening brace only', '{' + Plain, G);
        Form(Target, Op, 'closing brace only', Plain + '}', G);
        Form(Target, Op, 'lower case braced', LowerCase(Braced), G);
        Form(Target, Op, 'lower case plain', LowerCase(Plain), G);
        Form(Target, Op, '32 digits', DelChr(Plain, '=', '-'), G);
        Form(Target, Op, '32 digits in braces', '{' + DelChr(Plain, '=', '-') + '}', G);
        Form(Target, Op, 'zero blanks around braced', ' ' + ZeroBraced + ' ', Zero);
        Form(Target, Op, 'zero 32 digits', PadStr('', 32, '0'), Zero);
        Form(Target, Op, 'zero parentheses', '(' + Format(Zero, 0, 4) + ')', Zero);
    end;

    [Test]
    procedure Media_Forms_AssignText()
    begin
        Clear(Observer);
        Forms('pic', 'form assign text');
        Observer.Expect('braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Forms_ValidateText()
    begin
        Clear(Observer);
        Forms('pic', 'form validate text');
        Observer.Expect('braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Forms_AssignCode()
    begin
        Clear(Observer);
        Forms('pic', 'form assign code');
        Observer.Expect('braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Media_Forms_ValidateCode()
    begin
        Clear(Observer);
        Forms('pic', 'form validate code');
        Observer.Expect('braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: hv=No null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: hv=No null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Forms_AssignText()
    begin
        Clear(Observer);
        Forms('pics', 'form assign text');
        Observer.Expect('braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Forms_ValidateText()
    begin
        Clear(Observer);
        Forms('pics', 'form validate text');
        Observer.Expect('braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Forms_AssignCode()
    begin
        Clear(Observer);
        Forms('pics', 'form assign code');
        Observer.Expect('braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Forms_ValidateCode()
    begin
        Clear(Observer);
        Forms('pics', 'form validate code');
        Observer.Expect('braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank before braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blank after braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks around plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('blanks only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('parentheses plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('parentheses inside braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('opening brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('closing brace only', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('lower case braced', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('lower case plain', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits', 'ok: count=0 null=No eq assigned=Yes');
        Observer.Expect('32 digits in braces', 'error: Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits. | InvalidGuidFormat');
        Observer.Expect('zero blanks around braced', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero 32 digits', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Expect('zero parentheses', 'ok: count=0 null=Yes eq assigned=Yes');
        Observer.Verify();
    end;

    // ---- H8: an id nobody holds
    [Test]
    procedure Media_Unheld_Exports()
    begin
        Clear(Observer);
        One('pic', 'unheld', 'unheld describe');
        One('pic', 'unheld', 'unheld export');
        One('pic', 'unheld', 'unheld export after modify get');
        One('pic', 'unheld', 'unheld orphans');
        One('pic', 'unheld', 'unheld clear modify');
        One('pic', 'unheld', 'unheld delete row');
        Observer.Expect('unheld describe', 'ok: hv=No null=No eq assigned=Yes / tm row=No');
        Observer.Expect('unheld export', 'ok: export=No len=0');
        Observer.Expect('unheld export after modify get', 'ok: hv=No / export=No len=0');
        Observer.Expect('unheld orphans', 'ok: in orphans=No');
        Observer.Expect('unheld clear modify', 'ok: hv=No null=Yes');
        Observer.Expect('unheld delete row', 'ok: deleted / tm row=No');
        Observer.Verify();
    end;

    [Test]
    procedure MediaSet_Unheld_Reads_Members()
    begin
        Clear(Observer);
        One('pics', 'unheld', 'unheld set describe');
        One('pics', 'unheld', 'unheld set item');
        One('pics', 'unheld', 'unheld set orphans');
        One('pics', 'unheld', 'unheld set remove');
        One('pics', 'unheld', 'unheld set insert');
        Observer.Expect('unheld set describe', 'ok: count=0 null=No eq assigned=Yes / tm row=No');
        Observer.Expect('unheld set item', 'error: Argument was out of range: index. | ArgumentOutOfRange');
        Observer.Expect('unheld set orphans', 'ok: in orphans=No');
        Observer.Expect('unheld set remove', 'ok: remove=No');
        Observer.Expect('unheld set insert', 'ok: insert=No');
        Observer.Verify();
    end;
}

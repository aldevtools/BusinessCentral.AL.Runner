codeunit 50200 "LT11286N T01"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_Codeunit_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(L.Label(), 'Base label [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50201 "LT11286N T02"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_Codeunit_3079()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(3079);
        Check(L.Label(), 'Base label [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50202 "LT11286N T03"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_MaxLength_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(L.ShortLabel(), 'Short [');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50203 "LT11286N T04"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_SameAppTableExt_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(R.SameLabel(), 'Same local [DE]|Same global [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50204 "LT11286N T05"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_SameAppTableExt_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.SameLabel(), 'Same local [DE]|Same global [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50205 "LT11286N T06"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_OtherAppTableExt_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.OtherLabel(), 'Other local [DE]|Other global [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50206 "LT11286N T07"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_OtherAppTableExt_2067()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2067);
        Check(R.OtherLabel(), 'Other local [NL]|Other global [NL]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50207 "LT11286N T08"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_OtherAppTableExt_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(R.OtherLabel(), 'Other local [DE]|Other global [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50208 "LT11286N T09"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure Label_OtherAppTableExt_1036_NoFile()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1036);
        Check(R.OtherLabel(), 'Other local|Other global');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50209 "LT11286N T10"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    [HandlerFunctions('Msgs')]
    procedure Label_OtherAppPageExt_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P2.OpenView();
        Check(Msg, 'Page ext label [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50210 "LT11286N T11"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    [HandlerFunctions('Msgs')]
    procedure Label_OtherAppReportExt_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Report.RunModal(Report::"LT11286N Rep", false);
        Check(Msg, 'Report ext label [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50211 "LT11286N T12"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TableCaption_2055_Kept()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(R.TableCaption(), 'LT11286N Row');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50212 "LT11286N T13"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_OneForeignModify_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(OneMod), 'OneMod modcap [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50213 "LT11286N T14"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_OtherAppExtField_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(R.FieldCaption(XPlain), 'XPlain cap [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50214 "LT11286N T15"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldRef_Cc3_2067()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2067);
        Check(RR.Field(11).Caption(), 'Cc3 literal');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50215 "LT11286N T16"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(Cc3), 'Cc3 literal');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50216 "LT11286N T17"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.Cc3.Caption(), 'Cc3 literal');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50217 "LT11286N T18"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_CcEmpty3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.CcEmpty3.Caption(), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50218 "LT11286N T19"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_CcEmpty_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.CcEmpty.Caption(), 'CcEmpty cap [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50219 "LT11286N T20"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_Plain_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.Plain.Caption(), 'Plain cap [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50220 "LT11286N T21"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure GetFilters_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        R.SetRange(Cc3, 1);
        Check(R.GetFilters(), 'Cc3 cap: 1');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50221 "LT11286N T22"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_Cc3_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror R.TestField(Cc3);
        Check(GetLastErrorText(), 'Cc3 literal must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50222 "LT11286N T23"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_Plain_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror R.TestField(Plain);
        Check(GetLastErrorText(), 'Plain cap must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50223 "LT11286N T24"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldMismatch_Cc3_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror R.TestField(Cc3, 5);
        Check(GetLastErrorText(), 'Cc3 literal must be equal to ''5''  in LT11286N Row: Row No=A. Current value is ''0''.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50224 "LT11286N T25"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldError_Cc3_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror R.FieldError(Cc3);
        Check(GetLastErrorText(), 'Cc3 literal must not be 0 in LT11286N Row Row No=''A''.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50225 "LT11286N T26"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        asserterror R.TestField(Cc3);
        Check(GetLastErrorText(), 'Cc3 literal must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50226 "LT11286N T27"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_Plain_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        asserterror R.TestField(Plain);
        Check(GetLastErrorText(), 'Plain cap must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50227 "LT11286N T28"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldMismatch_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        asserterror R.TestField(Cc3, 5);
        Check(GetLastErrorText(), 'Cc3 literal must be equal to ''5''  in LT11286N Row: Row No=A. Current value is ''0''.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50228 "LT11286N T29"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldError_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        asserterror R.FieldError(Cc3);
        Check(GetLastErrorText(), 'Cc3 literal must not be 0 in LT11286N Row Row No=''A''.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50229 "LT11286N T30"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_CcMl_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror R.TestField(CcMl);
        Check(GetLastErrorText(), 'CcMl cap must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50230 "LT11286N T31"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure TestFieldBlank_RecordRef_1033()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1033);
        asserterror RR.Field(11).TestField();
        Check(GetLastErrorText(), 'Cc3 literal must have a value in LT11286N Row: Row No=A. It cannot be zero or empty.');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50231 "LT11286N T32"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure OptionCaption_2055_Kept()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(Format(R.Kind), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50232 "LT11286N T33"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_CcMl_1031_Kept()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(CcMl), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50233 "LT11286N T34"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_SameModify_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(SameMod), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50234 "LT11286N T35"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_SameModifyClass_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(SameModCc), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50235 "LT11286N T36"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_TwoModifies_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(R.FieldCaption(TwoMod), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50236 "LT11286N T37"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure FieldCaption_SameAppExtField_2055()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(2055);
        Check(R.FieldCaption(SPlain), 'SPlain cap [DE]');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50237 "LT11286N T38"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_CcMl_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.CcMl.Caption(), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50238 "LT11286N T39"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_Own_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.Own.Caption(), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50239 "LT11286N T40"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure PageCaption_OwnCaption_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        P.OpenView();
        Check(P.OwnCaption.Caption(), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

codeunit 50240 "LT11286N T41"
{
    Subtype = Test;

    var
        Msg: Text;

    [Test]
    procedure QueryColumnCaption_Cc3_1031()
    var
        R: Record "LT11286N Row";
        RR: RecordRef;
        P: TestPage "LT11286N Card";
        P2: TestPage "LT11286N Card Two";
        Q: Query "LT11286N Query";
        L: Codeunit "LT11286N Base Lbl";
    begin
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Insert();
        RR.GetTable(R);
        GlobalLanguage(1031);
        Check(Q.ColumnCaption(Cc3), '');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('GOT[%1]', Got);
    end;

    [MessageHandler]
    procedure Msgs(Message: Text[1024])
    begin
        Msg := Message;
    end;
}

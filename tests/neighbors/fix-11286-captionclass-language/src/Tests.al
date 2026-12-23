codeunit 50151 "LT11286N Tests"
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
        Check(GetLastErrorText(), 'Cc3 cap must be equal to ''5''  in LT11286N Row: Row No=A. Current value is ''0''.');
    end;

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
        Check(GetLastErrorText(), 'Cc3 cap must not be 0 in LT11286N Row Row No=''A''.');
    end;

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
        Check(GetLastErrorText(), 'Cc3 cap must be equal to ''5''  in LT11286N Row: Row No=A. Current value is ''0''.');
    end;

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
        Check(GetLastErrorText(), 'Cc3 cap must not be 0 in LT11286N Row Row No=''A''.');
    end;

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

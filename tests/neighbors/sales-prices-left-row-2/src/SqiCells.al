// What BC keeps of the view OnInit writes, per open route and handed record (issue 11270; BC 28.5, corpus PR 2568).
table 50883 "NB SQI Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Tag; Code[10]) { }
        field(3; Grp; Code[10]) { }
        field(4; Seq; Integer) { }
        field(5; Ord; Code[10]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(K2; Tag) { }
        key(K3; Ord) { }
    }
}

table 50884 "NB SQI Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Form; Code[20]) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50883 "NB SQI Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Value: Text)
    begin
        if StrLen(Entries) < 1500 then
            Entries += Value + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Seed(Form: Code[20])
    var
        Row: Record "NB SQI Row";
        Cfg: Record "NB SQI Cfg";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 6 do begin
            Row.Init();
            Row."No." := I;
            Row.Tag := CopyStr('FEDCBA', I, 1);
            Row.Seq := I;
            Row.Ord := CopyStr('361524', I, 1);
            if I in [2, 4, 5] then
                Row.Grp := 'S'
            else
                Row.Grp := 'H';
            Row.Insert();
        end;
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.Form := Form;
        Cfg.Insert();
    end;

    procedure View(var Row: Record "NB SQI Row") Result: Text
    var
        Group: Integer;
    begin
        Group := Row.FilterGroup();
        Result := 'g' + Format(Group) + ' ' + Row.CurrentKey() + '/' + Format(Row.Ascending(), 0, 9);
        Row.FilterGroup(0);
        Result += ' 0=' + Row.GetFilters();
        Row.FilterGroup(2);
        Result += ' 2=' + Row.GetFilters();
        Row.FilterGroup(4);
        Result += ' 4=' + Row.GetFilters();
        Row.FilterGroup(Group);
    end;
}

page 50883 "NB SQI List"
{
    PageType = List;
    SourceTable = "NB SQI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Control1)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Seq; Rec.Seq) { ApplicationArea = All; }
                field(Ord; Rec.Ord) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQI Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'NONE_G2':
                begin Rec.FilterGroup(2); end;
            'NONE_G4':
                begin Rec.FilterGroup(4); end;
            'RESET_G0':
                begin Rec.Reset(); end;
            'RESET_G2':
                begin Rec.Reset(); Rec.FilterGroup(2); end;
            'RESET_G4':
                begin Rec.Reset(); Rec.FilterGroup(4); end;
            'NARROW_G0':
                begin Rec.SetRange(Seq, 3, 4); end;
            'NARROW_G2':
                begin Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(2); end;
            'NARROW_G4':
                begin Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(4); end;
            'WIDE_G0':
                begin Rec.SetRange(Seq, 1, 6); end;
            'WIDE_G2':
                begin Rec.SetRange(Seq, 1, 6); Rec.FilterGroup(2); end;
            'WIDE_G4':
                begin Rec.SetRange(Seq, 1, 6); Rec.FilterGroup(4); end;
            'CLEAR_G0':
                begin Rec.SetRange(Seq); end;
            'CLEAR_G2':
                begin Rec.SetRange(Seq); Rec.FilterGroup(2); end;
            'CLEAR_G4':
                begin Rec.SetRange(Seq); Rec.FilterGroup(4); end;
            'FIELDB_G0':
                begin Rec.SetRange(Grp, 'S'); end;
            'FIELDB_G2':
                begin Rec.SetRange(Grp, 'S'); Rec.FilterGroup(2); end;
            'FIELDB_G4':
                begin Rec.SetRange(Grp, 'S'); Rec.FilterGroup(4); end;
            'KEY_G0':
                begin Rec.SetCurrentKey(Tag); end;
            'KEY_G2':
                begin Rec.SetCurrentKey(Tag); Rec.FilterGroup(2); end;
            'KEY_G4':
                begin Rec.SetCurrentKey(Tag); Rec.FilterGroup(4); end;
            'DESC_G0':
                begin Rec.Ascending(false); end;
            'DESC_G2':
                begin Rec.Ascending(false); Rec.FilterGroup(2); end;
            'DESC_G4':
                begin Rec.Ascending(false); Rec.FilterGroup(4); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQI Log";
    begin
        Log.Add('O ' + Log.View(Rec));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQI Log";
    begin
        Log.Add('C ' + Format(Rec."No."));
    end;
}

page 50884 "NB SQI Card"
{
    PageType = Card;
    SourceTable = "NB SQI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Seq; Rec.Seq) { ApplicationArea = All; }
                field(Ord; Rec.Ord) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    var
        Cfg: Record "NB SQI Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'NONE_G2':
                begin Rec.FilterGroup(2); end;
            'NONE_G4':
                begin Rec.FilterGroup(4); end;
            'RESET_G0':
                begin Rec.Reset(); end;
            'RESET_G2':
                begin Rec.Reset(); Rec.FilterGroup(2); end;
            'RESET_G4':
                begin Rec.Reset(); Rec.FilterGroup(4); end;
            'NARROW_G0':
                begin Rec.SetRange(Seq, 3, 4); end;
            'NARROW_G2':
                begin Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(2); end;
            'NARROW_G4':
                begin Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(4); end;
            'WIDE_G0':
                begin Rec.SetRange(Seq, 1, 6); end;
            'WIDE_G2':
                begin Rec.SetRange(Seq, 1, 6); Rec.FilterGroup(2); end;
            'WIDE_G4':
                begin Rec.SetRange(Seq, 1, 6); Rec.FilterGroup(4); end;
            'CLEAR_G0':
                begin Rec.SetRange(Seq); end;
            'CLEAR_G2':
                begin Rec.SetRange(Seq); Rec.FilterGroup(2); end;
            'CLEAR_G4':
                begin Rec.SetRange(Seq); Rec.FilterGroup(4); end;
            'FIELDB_G0':
                begin Rec.SetRange(Grp, 'S'); end;
            'FIELDB_G2':
                begin Rec.SetRange(Grp, 'S'); Rec.FilterGroup(2); end;
            'FIELDB_G4':
                begin Rec.SetRange(Grp, 'S'); Rec.FilterGroup(4); end;
            'KEY_G0':
                begin Rec.SetCurrentKey(Tag); end;
            'KEY_G2':
                begin Rec.SetCurrentKey(Tag); Rec.FilterGroup(2); end;
            'KEY_G4':
                begin Rec.SetCurrentKey(Tag); Rec.FilterGroup(4); end;
            'DESC_G0':
                begin Rec.Ascending(false); end;
            'DESC_G2':
                begin Rec.Ascending(false); Rec.FilterGroup(2); end;
            'DESC_G4':
                begin Rec.Ascending(false); Rec.FilterGroup(4); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQI Log";
    begin
        Log.Add('O ' + Log.View(Rec));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQI Log";
    begin
        Log.Add('C ' + Format(Rec."No."));
    end;
}

codeunit 50851 "NB SQI openedit nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_openedit_nothing_narrow_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_openedit_nothing_fieldb_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_openedit_nothing_wide_g4()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G4');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g4 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_openedit_nothing_key_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_openedit_nothing_desc_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G2');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50852 "NB SQI run nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_run_nothing_narrow_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List");
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 3..4 2= 4=;C 3;C 4;C 0;rows=340;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_run_nothing_fieldb_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List");
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./true 0=Grp: S 2= 4=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_run_nothing_wide_g4()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G4');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List");
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g4 No./true 0=Seq: 1..6 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_run_nothing_key_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List");
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Tag/true 0= 2= 4=;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_run_nothing_desc_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G2');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List");
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./false 0= 2= 4=;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50853 "NB SQI modal nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modal_nothing_narrow_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        Page.RunModal(Page::"NB SQI List");
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 3..4 2= 4=;C 3;C 4;C 0;rows=340;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modal_nothing_fieldb_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        Page.RunModal(Page::"NB SQI List");
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./true 0=Grp: S 2= 4=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modal_nothing_wide_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G4');
        Log.Take();
        Page.RunModal(Page::"NB SQI List");
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g4 No./true 0=Seq: 1..6 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modal_nothing_key_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        Page.RunModal(Page::"NB SQI List");
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Tag/true 0= 2= 4=;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50854 "NB SQI used nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_used_nothing_narrow_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List") = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 3..4 2= 4=;C 3;C 4;rows=34;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_used_nothing_fieldb_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List") = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g2 No./true 0=Grp: S 2= 4=;C 2;C 4;C 5;rows=245;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_used_nothing_wide_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G4');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List") = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g4 No./true 0=Seq: 1..6 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;rows=123456;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_used_nothing_key_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List") = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Tag/true 0= 2= 4=;C 6;C 5;C 4;C 3;C 2;C 1;rows=654321;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50855 "NB SQI runrec nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_runrec_nothing_narrow_g4()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G4');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_nothing_key_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_nothing_none_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NONE_G2');
        Log.Take();
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50856 "NB SQI runrec filter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_runrec_filter_reset_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_filter_narrow_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_filter_wide_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_filter_clear_g4()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('CLEAR_G4');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_filter_fieldb_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_filter_fieldb_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50857 "NB SQI runrec key"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_runrec_key_key_g0()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        Row.SetCurrentKey(Ord);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_key_key_g2()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Row.SetCurrentKey(Ord);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    procedure SQI_runrec_key_desc_g4()
    var
        P: TestPage "NB SQI List";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G4');
        Log.Take();
        Row.SetCurrentKey(Ord);
        P.Trap();
        Page.Run(Page::"NB SQI List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50858 "NB SQI handlerrec nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_nothing_narrow_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G4');
        Log.Take();
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_nothing_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_nothing_none_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NONE_G2');
        Log.Take();
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [PageHandler]
    procedure PH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50859 "NB SQI handlerrec filter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_reset_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_narrow_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_wide_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_clear_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('CLEAR_G4');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_fieldb_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_filter_fieldb_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [PageHandler]
    procedure PH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50860 "NB SQI handlerrec key"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_key_key_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_key_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQI_handlerrec_key_desc_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G4');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.Run(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [PageHandler]
    procedure PH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50861 "NB SQI modalrec nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_nothing_narrow_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G4');
        Log.Take();
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_nothing_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_nothing_none_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NONE_G2');
        Log.Take();
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50862 "NB SQI modalrec filter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_reset_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_narrow_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_wide_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_clear_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('CLEAR_G4');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_fieldb_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_filter_fieldb_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50863 "NB SQI modalrec key"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_key_key_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_key_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_key_desc_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G4');
        Log.Take();
        Row.SetCurrentKey(Ord);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;C 0;rows=3516420;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50864 "NB SQI modalrec desc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_desc_desc_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G0');
        Log.Take();
        Row.Ascending(false);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_desc_key_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G4');
        Log.Take();
        Row.Ascending(false);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_modalrec_desc_reset_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G2');
        Log.Take();
        Row.Ascending(false);
        Page.RunModal(Page::"NB SQI List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;C 0;rows=6543210;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50865 "NB SQI usedrec nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_nothing_narrow_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G4');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;rows=123456;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_nothing_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;rows=123456;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_nothing_none_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NONE_G2');
        Log.Take();
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=;C 1;C 2;C 3;C 4;C 5;C 6;rows=123456;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50866 "NB SQI usedrec filter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_reset_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_narrow_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('NARROW_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_wide_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_clear_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('CLEAR_G4');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_fieldb_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_filter_fieldb_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G2');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50867 "NB SQI usedrec key"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_key_key_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G0');
        Log.Take();
        Row.SetCurrentKey(Ord);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;rows=351642;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_key_key_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G2');
        Log.Take();
        Row.SetCurrentKey(Ord);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;rows=351642;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_key_desc_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G4');
        Log.Take();
        Row.SetCurrentKey(Ord);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 Ord/true 0= 2= 4=;C 3;C 5;C 1;C 6;C 4;C 2;rows=351642;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50868 "NB SQI usedrec desc"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_desc_desc_g0()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('DESC_G0');
        Log.Take();
        Row.Ascending(false);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;rows=654321;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_desc_key_g4()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('KEY_G4');
        Log.Take();
        Row.Ascending(false);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;rows=654321;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQI_usedrec_desc_reset_g2()
    var
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('RESET_G2');
        Log.Take();
        Row.Ascending(false);
        if Page.RunModal(Page::"NB SQI List", Row) = Action::LookupOK then
            ;
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./false 0= 2= 4=;C 1;C 6;C 5;C 4;C 3;C 2;C 1;rows=654321;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQI List") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;

    [ModalPageHandler]
    procedure MH1(var P: TestPage "NB SQI List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50869 "NB SQI card runrec filter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_cardrunrec_filter_wide_g0()
    var
        P: TestPage "NB SQI Card";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('WIDE_G0');
        Log.Take();
        Row.SetRange(Seq, 2, 5);
        P.Trap();
        Page.Run(Page::"NB SQI Card", Row);
        Log.Add(Read2(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Seq: 2..5 2= 4=;C 2;C 2;C 3;C 4;C 5;rows=2345;');
        Np.Verify();
    end;

    local procedure Read2(var P: TestPage "NB SQI Card") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

codeunit 50870 "NB SQI card openedit nothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQI Log";

    [Test]
    procedure SQI_cardopenedit_nothing_fieldb_g4()
    var
        P: TestPage "NB SQI Card";
        Row: Record "NB SQI Row";
    begin
        Np.Discard();
        Log.Seed('FIELDB_G4');
        Log.Take();
        P.OpenEdit();
        Log.Add(Read2(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g4 No./true 0= 2= 4=;C 1;C 1;C 2;C 3;C 4;C 5;C 6;rows=123456;');
        Np.Verify();
    end;

    local procedure Read2(var P: TestPage "NB SQI Card") Result: Text
    var
        I: Integer;
    begin
        Result := 'rows=';
        if P.First() then begin
            Result += P."No.".Value();
            while (I < 8) and P.Next() do begin
                I += 1;
                Result += P."No.".Value();
            end;
        end;
    end;
}

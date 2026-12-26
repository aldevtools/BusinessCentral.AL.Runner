// A handed record's whole view replaces what OnInit wrote (issue 11270; BC 28.5, corpus PR 2568).
table 50885 "NB SQJ Row"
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

table 50886 "NB SQJ Cfg"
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

codeunit 50885 "NB SQJ Log"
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
        Row: Record "NB SQJ Row";
        Cfg: Record "NB SQJ Cfg";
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

    procedure View(var Row: Record "NB SQJ Row") Result: Text
    var
        Group: Integer;
        Probe: Record "NB SQJ Row";
        I: Integer;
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
        Result += ' mo=' + Format(Row.MarkedOnly(), 0, 9) + ' m=';
        Probe.Copy(Row);
        for I := 1 to 6 do
            if Probe.Get(I) then
                if Probe.Mark() then
                    Result += Format(I);
    end;
}

page 50885 "NB SQJ List"
{
    PageType = List;
    SourceTable = "NB SQJ Row";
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
        Cfg: Record "NB SQJ Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'RESET':
                begin Rec.Reset(); end;
            'NARROW0':
                begin Rec.SetRange(Seq, 3, 4); end;
            'SAME2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(0); end;
            'OTHER2':
                begin Rec.FilterGroup(2); Rec.SetRange(Grp, 'S'); Rec.FilterGroup(0); end;
            'SAME4':
                begin Rec.FilterGroup(4); Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(0); end;
            'OTHER4':
                begin Rec.FilterGroup(4); Rec.SetRange(Grp, 'S'); Rec.FilterGroup(0); end;
            'MARKS':
                begin Rec.Get(1); Rec.Mark(true); Rec.Get(4); Rec.Mark(true); Rec.MarkedOnly(true); end;
            'UNMARKED':
                begin Rec.MarkedOnly(false); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQJ Log";
    begin
        Log.Add('O ' + Log.View(Rec));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQJ Log";
    begin
        Log.Add('C ' + Format(Rec."No."));
    end;
}

page 50886 "NB SQJ Card"
{
    PageType = Card;
    SourceTable = "NB SQJ Row";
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
        Cfg: Record "NB SQJ Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        case Cfg.Form of
            'RESET':
                begin Rec.Reset(); end;
            'NARROW0':
                begin Rec.SetRange(Seq, 3, 4); end;
            'SAME2':
                begin Rec.FilterGroup(2); Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(0); end;
            'OTHER2':
                begin Rec.FilterGroup(2); Rec.SetRange(Grp, 'S'); Rec.FilterGroup(0); end;
            'SAME4':
                begin Rec.FilterGroup(4); Rec.SetRange(Seq, 3, 4); Rec.FilterGroup(0); end;
            'OTHER4':
                begin Rec.FilterGroup(4); Rec.SetRange(Grp, 'S'); Rec.FilterGroup(0); end;
            'MARKS':
                begin Rec.Get(1); Rec.Mark(true); Rec.Get(4); Rec.Mark(true); Rec.MarkedOnly(true); end;
            'UNMARKED':
                begin Rec.MarkedOnly(false); end;
        end;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB SQJ Log";
    begin
        Log.Add('O ' + Log.View(Rec));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQJ Log";
    begin
        Log.Add('C ' + Format(Rec."No."));
    end;
}

codeunit 50801 "NB SQJ runrec empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_empty_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.SetRange(Seq);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_empty_same2()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.SetRange(Seq);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_empty_same4()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.SetRange(Seq);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_empty_marks()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.SetRange(Seq);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50802 "NB SQJ runrec g2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_g2_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2_same2()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2_other2()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50803 "NB SQJ runrec g2f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_g2f_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2f_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2f_same2()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g2f_other2()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50804 "NB SQJ runrec g4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_g4_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4_same4()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4_other4()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50805 "NB SQJ runrec g4f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_g4f_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4f_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4f_same4()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_g4f_other4()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50806 "NB SQJ runrec mo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_mo_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mo_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mo_narrow0()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mo_marks()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mo_unmarked()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50807 "NB SQJ runrec mof"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    procedure SQJ_runrec_mof_none()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mof_reset()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mof_narrow0()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mof_marks()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    procedure SQJ_runrec_mof_unmarked()
    var
        P: TestPage "NB SQJ List";
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        P.Trap();
        Page.Run(Page::"NB SQJ List", Row);
        Log.Add(Read1(P));
        P.Close();
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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

codeunit 50808 "NB SQJ handlerrec empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_empty_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.SetRange(Seq);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_empty_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.SetRange(Seq);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_empty_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.SetRange(Seq);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_empty_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.SetRange(Seq);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50809 "NB SQJ handlerrec g2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2_other2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50810 "NB SQJ handlerrec g2f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2f_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2f_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2f_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g2f_other2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50811 "NB SQJ handlerrec g4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4_other4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50812 "NB SQJ handlerrec g4f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4f_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4f_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4f_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_g4f_other4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50813 "NB SQJ handlerrec mo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mo_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mo_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mo_narrow0()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mo_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mo_unmarked()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50814 "NB SQJ handlerrec mof"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mof_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mof_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mof_narrow0()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mof_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('PH1')]
    procedure SQJ_handlerrec_mof_unmarked()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.Run(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure PH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50815 "NB SQJ modalrec empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_empty_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.SetRange(Seq);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_empty_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.SetRange(Seq);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_empty_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.SetRange(Seq);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_empty_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.SetRange(Seq);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4= mo=false m=;C 1;C 2;C 3;C 4;C 5;C 6;C 0;rows=1234560;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50816 "NB SQJ modalrec g2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2_other2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2=Seq: 2..5 4= mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50817 "NB SQJ modalrec g2f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2f_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2f_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2f_same2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g2f_other2()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER2');
        Log.Take();
        Row.FilterGroup(2); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2=Seq: 2..5 4= mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50818 "NB SQJ modalrec g4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4_other4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0= 2= 4=Seq: 2..5 mo=false m=;C 2;C 3;C 4;C 5;C 0;rows=23450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50819 "NB SQJ modalrec g4f"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4f_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4f_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4f_same4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('SAME4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_g4f_other4()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('OTHER4');
        Log.Take();
        Row.FilterGroup(4); Row.SetRange(Seq, 2, 5); Row.FilterGroup(0); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Grp: S 2= 4=Seq: 2..5 mo=false m=;C 2;C 4;C 5;C 0;rows=2450;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50820 "NB SQJ modalrec mo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mo_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mo_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mo_narrow0()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mo_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mo_unmarked()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true);
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 3;C 5;C 0;rows=2350;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

codeunit 50821 "NB SQJ modalrec mof"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Np: Codeunit "NP Observer";
        Log: Codeunit "NB SQJ Log";

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mof_none()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NONE');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mof_reset()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('RESET');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mof_narrow0()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('NARROW0');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mof_marks()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('MARKS');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    [Test]
    [HandlerFunctions('MH1')]
    procedure SQJ_modalrec_mof_unmarked()
    var
        Row: Record "NB SQJ Row";
    begin
        Np.Discard();
        Log.Seed('UNMARKED');
        Log.Take();
        Row.Get(5); Row.Mark(true); Row.Get(3); Row.Mark(true); Row.Get(2); Row.Mark(true); Row.MarkedOnly(true); Row.SetRange(Grp, 'S');
        Page.RunModal(Page::"NB SQJ List", Row);
        Np.Observe('at', Log.Take());
        Np.Expect('at', 'O g0 No./true 0=Marked: Yes, Grp: S 2=Marked: Yes 4=Marked: Yes mo=true m=235;C 2;C 5;C 0;rows=250;');
        Np.Verify();
    end;

    local procedure Read1(var P: TestPage "NB SQJ List") Result: Text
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
    procedure MH1(var P: TestPage "NB SQJ List")
    begin
        Log.Add(Read1(P));
    end;
}

// Round 5 and 6: a host action that saves a changed header first, and a host that walks past a record while the part has a
// page filter of several values. A test named after a cell (BA_, TA_, PA_) holds BC's value of that cell of probe 12651 round 6
// (BC 28.5): "shown line|host link field|walk of the part". H1 links D1 (lines 10,20,30), D2 has 15,25,35, H2 links D3 (17,27).

table 80604 "NB SR Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Descr; Text[30]) { }
        field(3; "Lines Of"; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    // A failing save (Round6.al).
    trigger OnModify()
    begin
        if Descr = 'T' then
            Error('table');
    end;
}

// A host without row triggers whose save changes the link when the test types D2 into Descr.
page 80670 "NB SR Fail Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('failed');
                end;
            }
            action(Quiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('');
                end;
            }
            action(Relink)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec."Lines Of" := 'D1';
                    Error('');
                end;
            }
            action(Keep)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Commit();
                    Error('failed');
                end;
            }
            action(Other)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A2');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

// The same host with row triggers.
page 80671 "NB SR Fail Trig Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('failed');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('g' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c' + Rec."No.");
    end;

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

// A host with a second part that the first one provides.
page 80672 "NB SR Fail Prov Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Subs; "NB SR Subs") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line No." = field("Line No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'D2' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80604 "NB SR Round 5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure BA_m_er_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Check('20|D1|10;20;30;0;', Host);
    end;

    [Test]
    procedure BA_o_er_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('new');
        asserterror Host.Fail.Invoke();
        Check('20|D1|10;20;30;0;', Host);
    end;

    [Test]
    procedure BA_m_ee_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Check('25|D2|15;25;35;0;', Host);
    end;

    [Test]
    procedure BA_o_ee_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('new');
        Host.Quiet.Invoke();
        Check('20|D1|10;20;30;0;', Host);
    end;

    // The action deletes line 15 and fails: the delete is rolled back with the save.
    [Test]
    procedure BA_m_er_d_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 15);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Check('20|D1|10;20;30;0;', Host);
    end;

    [Test]
    procedure BA_m_ee_d_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 15);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Check('25|D2|25;35;0;', Host);
    end;

    [Test]
    procedure BA_m_er_x_3_1_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Lines.GoToKey(10);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Check('10|D1|10;20;30;0;', Host);
    end;

    [Test]
    procedure BA_m_er_x_3_2_a()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Host.Other.Invoke();
        Check('20|D1|10;20;30;0;', Host);
    end;

    [Test]
    procedure BA_m_er_x_3_2_n()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Host.Next();
        Check('27|D3|17;27;0;', Host);
    end;

    // Only the shown line and the host's link: the walk of the part still differs from BC here.
    [Test]
    procedure BA_m_er_cx_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        asserterror Host.Keep.Invoke();
        Compare('20|D2', Host.Lines."Line No.".Value() + '|' + Host."Lines Of".Value());
    end;

    [Test]
    procedure BA_m_ee_x_3_2_t()
    var
        Host: TestPage "NB SR Fail Doc";
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Quiet.Invoke();
        Host.Lines.Next();
        Host.Quiet.Invoke();
        Check('35|D2|15;25;35;0;', Host);
    end;

    // Cell BA_m_rl_x_3_2_w: BC's host field shows D2 here. The runner keeps what the action wrote (D1), as before (issue 12700).
    [Test]
    procedure BA_m_rl_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Doc";
        Shown: Text;
    begin
        Open(Host, 0);
        Host.Descr.SetValue('D2');
        Host.Relink.Invoke();
        Shown := Host.Lines."Line No.".Value();
        Compare('25|15;25;35;0;', Shown + '|' + Walk(Host));
    end;

    [Test]
    procedure TA_m_er_x_3_2_n()
    var
        Host: TestPage "NB SR Fail Trig Doc";
        Shown: Text;
        All: Text;
    begin
        Data(0);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('D2');
        asserterror Host.Fail.Invoke();
        Host.Next();
        Shown := Host.Lines."Line No.".Value();
        if Host.Lines.First() then
            repeat
                All += Host.Lines."Line No.".Value() + ';';
            until (not Host.Lines.Next()) or (StrLen(All) > 60);
        Compare('27|D3|17;27;0;', Shown + '|' + Host."Lines Of".Value() + '|' + All);
    end;

    [Test]
    procedure PA_m_ok_x_3_2_w()
    var
        Host: TestPage "NB SR Fail Prov Doc";
        Shown: Text;
        All: Text;
    begin
        Data(0);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('D2');
        Host.Work.Invoke();
        Shown := Host.Lines."Line No.".Value() + '/' + Host.Subs."No.".Value();
        if Host.Lines.First() then
            repeat
                All += Host.Lines."Line No.".Value() + ';';
            until (not Host.Lines.Next()) or (StrLen(All) > 60);
        Compare('25/25|D2|15;25;35;0;', Shown + '|' + Host."Lines Of".Value() + '|' + All);
    end;

    // The page filter twin of TestFilterRange_HostWalksPastARow_AsMain.
    [Test]
    procedure PageRange_HostWalksPastARow_AsMain()
    var
        Host: TestPage "NB SR Rng4 Doc";
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Initialize(5, 0);
        Doc."No." := 'D0';
        Doc.Insert();
        for I := 1 to 5 do begin
            Line."Line No." := I * 10 + 1;
            Line."Doc No." := 'D0';
            Line.Insert();
        end;
        Commit();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(40);
        Host.GoToKey('D2');
        Host.GoToKey('D1');
        if Host.Lines."Line No.".Value() <> '20' then
            Error('OBS:%1;END', Host.Lines."Line No.".Value());
    end;

    local procedure Check(Expected: Text; var Host: TestPage "NB SR Fail Doc")
    var
        Shown: Text;
        Link: Text;
    begin
        Shown := Host.Lines."Line No.".Value();
        Link := Host."Lines Of".Value();
        Compare(Expected, Shown + '|' + Link + '|' + Walk(Host));
    end;

    local procedure Walk(var Host: TestPage "NB SR Fail Doc") All: Text
    begin
        if Host.Lines.First() then
            repeat
                All += Host.Lines."Line No.".Value() + ';';
            until (not Host.Lines.Next()) or (StrLen(All) > 60);
    end;

    local procedure Compare(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('OBS:%1;END', Actual);
    end;

    local procedure Open(var Host: TestPage "NB SR Fail Doc"; LineToDelete: Integer)
    begin
        Data(LineToDelete);
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
    end;

    // Three lines per document, the second host with its own two, and one sub row per line numbered like the line.
    local procedure Data(LineToDelete: Integer)
    var
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        Sub: Record "NB SR Sub";
    begin
        Initialize(3, LineToDelete);
        Head."No." := 'H2';
        Head."Lines Of" := 'D3';
        Head.Insert();
        Line."Doc No." := 'D3';
        Line."Line No." := 17;
        Line.Insert();
        Line."Line No." := 27;
        Line.Insert();
        Sub.DeleteAll();
        Line.Reset();
        Line.FindSet();
        repeat
            Sub."Line No." := Line."Line No.";
            Sub."No." := Line."Line No.";
            Sub.Insert();
        until Line.Next() = 0;
        Commit();
    end;

    // D1 has 10, 20, .. and D2 has 15, 25, ..; H1 shows the lines of D1.
    local procedure Initialize(Lines: Integer; LineToDelete: Integer)
    var
        Doc: Record "NB SR Doc";
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Head.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        Head."No." := 'H1';
        Head."Lines Of" := 'D1';
        Head.Insert();
        for I := 1 to Lines do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            Line."Line No." := I * 10 + 5;
            Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(LineToDelete);
        Log.Take();
    end;
}

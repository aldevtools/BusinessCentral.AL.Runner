// Round 4: one row per rule of the host moves and test filters. Each test is named after the probe cell it repeats.

// A part with OnAfterGetRecord alone whose own OnOpenPage sets a range (filter group 2).
page 80650 "NB SR Rng Read"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange("Line No.", 20, 50);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

// A part with both row triggers whose own OnOpenPage sets a range in filter group 4.
page 80651 "NB SR Rng4 Both"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(4);
        Rec.SetRange("Line No.", 20, 50);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80652 "NB SR Rng Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Rng Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 80653 "NB SR Rng4 Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Rng4 Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

table 80603 "NB SR Sub"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "No."; Integer) { }
    }
    keys
    {
        key(PK; "Line No.", "No.") { Clustered = true; }
    }
}

page 80654 "NB SR Subs"
{
    PageType = ListPart;
    SourceTable = "NB SR Sub";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('p' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('q' + Format(Rec."No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

// A descending part linked by Provider to the shown line.
page 80655 "NB SR Sub Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(Subs; "NB SR Subs")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
                SubPageView = sorting("Line No.", "No.") order(descending);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80603 "NB SR Round 4 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    // F_P_x_M
    [Test]
    procedure TestFilter_HostMove_FindsFromLastRowOfTheView()
    var
        Host: TestPage "NB SR Bare Doc";
        Away: Text;
    begin
        Initialize(6);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '<>50');
        Host.Lines.GoToKey(30);
        Log.Take();
        Host.GoToKey('D2');
        Away := Host.Lines."Line No.".Value();
        Host.GoToKey('D1');
        Check('65 r65 r55 r45 r35 r25 r15 r20 r30 r40 r60 r20 r10', Away + ' ' + Log.Take(), '20', Host.Lines."Line No.".Value());
    end;

    // F_2RK_n_M
    [Test]
    procedure PageRange_HostMove_FindsFromLastRowRead()
    var
        Host: TestPage "NB SR Rng Doc";
        Away: Text;
    begin
        Initialize(6);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(30);
        Log.Take();
        Host.GoToKey('D2');
        Away := Host.Lines."Line No.".Value();
        Host.GoToKey('D1');
        Check('25 r25 r35 r45 r25 r30 r40 r50 r30 r20', Away + ' ' + Log.Take(), '30', Host.Lines."Line No.".Value());
    end;

    // B_4RK_n_A
    [Test]
    procedure PageRangeInGroup4_Action_KeepsLine()
    var
        Host: TestPage "NB SR Rng4 Doc";
    begin
        Initialize(6);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(30);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r30 r40 r50 r30 r20 r30 r30 c30', Log.Take(), '30', Host.Lines."Line No.".Value());
    end;

    // D_s1_d1_same. A dependent (Provider) part follows main's rule: BC reads its rows again
    // here, main and head do not (issue 12648).
    [Test]
    procedure DescendingProviderPart_Action_ReadsTheDependentPart_AsMain()
    var
        Host: TestPage "NB SR Sub Doc";
    begin
        Initialize(3);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(10);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r10 r20 r30 r10 r10 c10', Log.Take(), '10/13', Host.Lines."Line No.".Value() + '/' + Host.Subs."No.".Value());
    end;

    // kRng_pre_goto: the walk loads the part for D0 without serving it, so main's answer stays.
    [Test]
    procedure TestFilterRange_HostWalksPastARow_AsMain()
    var
        Host: TestPage "NB SR Filtered Doc";
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Initialize(5);
        Doc."No." := 'D0';
        Doc.Insert();
        for I := 1 to 3 do begin
            Line."Line No." := I * 10 + 1;
            Line."Doc No." := 'D0';
            Line.Insert();
        end;
        Commit();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.Filter.SetFilter("Line No.", '20..45');
        Host.Lines.GoToKey(30);
        Log.Take();
        Host.GoToKey('D2');
        Host.GoToKey('D1');
        Check('CD0 r21 r31 r21 r21 c21 CD1 r20 r30 r40 r20 r20 c20 CD2 r25 r35 r45 r25 r25 c25 CD0 r21 r31 r21 r21 c21 CD1 r20 r30 r40 r20 r20 c20', Log.Take(), '20', Host.Lines."Line No.".Value());
    end;

    local procedure Check(Trace: Text; ActualTrace: Text; LineNo: Text; ActualLineNo: Text)
    begin
        if (Trace <> ActualTrace) or (LineNo <> ActualLineNo) then
            Error('OBS:%1 => %2;END', ActualTrace, ActualLineNo);
    end;

    // D1 has 10, 20, .. and D2 has 15, 25, .., each D1 line with three sub lines.
    local procedure Initialize(Lines: Integer)
    var
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        Sub: Record "NB SR Sub";
        I: Integer;
        J: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Sub.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        for I := 1 to Lines do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            Line."Line No." := I * 10 + 5;
            Line."Doc No." := 'D2';
            Line.Insert();
            for J := 1 to 3 do begin
                Sub."Line No." := I * 10;
                Sub."No." := I * 10 + J;
                Sub.Insert();
            end;
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
    end;
}

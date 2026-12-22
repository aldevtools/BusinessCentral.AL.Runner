// Facts of a Card action no cell of corpus PR 2058 has: a `with`, and an observation call on an object that is no codeunit. Below them, a
// List whose action writes the filter through SetView, CopyFilters or a table trigger, and a List on an Option key for the writers no cell reads back
// (SetRecFilter, SetSelectionFilter, CopyFilter; SetView and Copy on an Option field), which keep main's text.
//
// A `with` in the body of a Card action, or in the observation codeunit it calls. The lowering keeps only the statement inside a `with`,
// so its record expression, which can run code, is in no statement the gate reads. No cell of corpus PR 2058 has a `with`.
table 51700 "R11 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure Seed()
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Rec.Id := i;
            Rec.Flag := i in [2, 4];
            Rec.Insert();
        end;
    end;
}

table 51701 "R11 Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 51700 "R11 Pick"
{
    procedure Pick(): Integer
    begin
        Error('Pick ran');
    end;
}

codeunit 51701 "R11 Spec"
{
    var
        Others: array[2] of Record "R11 Other";
        Src: Codeunit "R11 Pick";
        Seen: Text;

    procedure Snap(Step: Text; var R: Record "R11 Row")
    begin
        Seen := Step;
    end;

    procedure SnapWith(Step: Text; var R: Record "R11 Row")
    begin
        with Others[Src.Pick()] do
            Seen := Step;
    end;
}

// The observation call on a Page or a Report variable: its first use runs OnInit, which writes the row the landing looks for.
page 51702 "R11 Page Spec"
{
    PageType = Card;
    SourceTable = "R11 Row";

    trigger OnInit()
    var
        R: Record "R11 Row";
    begin
        R.Get(2);
        R.Flag := false;
        R.Modify();
    end;

    procedure Snap(Step: Text; var R: Record "R11 Row")
    begin
    end;
}

report 51703 "R11 Report Spec"
{
    ProcessingOnly = true;

    trigger OnInitReport()
    var
        R: Record "R11 Row";
    begin
        R.Get(2);
        R.Flag := false;
        R.Modify();
    end;

    procedure Snap(Step: Text; var R: Record "R11 Row")
    begin
    end;
}

table 51704 "R11 Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Num; Integer)
        {
            trigger OnValidate()
            begin
                SetRange(Flag, true);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 51705 "R11 List"
{
    PageType = List;
    SourceTable = "R11 Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ByRange)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(ByView)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetView('where(Flag=const(true))');
                end;
            }
            action(ByCopyFilters)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other.SetRange(Flag, true);
                    Rec.CopyFilters(Other);
                end;
            }
            action(ByValidate)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Validate(Num, 1);
                end;
            }
            action(ByCopyFilter)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other.SetRange(Flag, true);
                    Other.CopyFilter(Flag, Rec.Flag);
                end;
            }
            action(ByCopy)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other := Rec;
                    Other.SetRange(Flag, true);
                    Rec.Copy(Other);
                end;
            }
            action(ByRecordRefView)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Ref.GetTable(Rec);
                    Ref.SetView('where(Flag=const(true))');
                    Ref.SetTable(Rec);
                end;
            }
        }
    }

    var
        Other: Record "R11 Line";
        Ref: RecordRef;
}

// The writers that filter the primary key, an Option field here.
table 51706 "R11 Kind"
{
    fields { field(1; Kind; Option) { OptionMembers = Quote,Order,Invoice; } }
    keys { key(PK; Kind) { Clustered = true; } }
}

page 51707 "R11 Kind List"
{
    PageType = List;
    SourceTable = "R11 Kind";
    ApplicationArea = All;

    layout { area(Content) { repeater(Rows) { field(KindCtl; Rec.Kind) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(ByRange)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Kind, Rec.Kind::Order);
                end;
            }
            action(ByRecFilter)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRecFilter();
                end;
            }
            action(BySelection)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.SetSelectionFilter(Rec);
                end;
            }
            action(ByView)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetView('where(Kind=const(Order))');
                end;
            }
            action(ByCopy)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other := Rec;
                    Other.SetRange(Kind, Other.Kind::Order);
                    Rec.Copy(Other);
                end;
            }
            action(ByCopyFilter)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other.SetRange(Kind, Other.Kind::Order);
                    Other.CopyFilter(Kind, Rec.Kind);
                end;
            }
            action(ByCopyFilters)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Other.SetRange(Kind, Other.Kind::Order);
                    Rec.CopyFilters(Other);
                end;
            }
            action(ByRecordRefRecFilter)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Ref.GetTable(Rec);
                    Ref.SetRecFilter();
                    Ref.SetTable(Rec);
                end;
            }
            action(ByRecFilterThenRange)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRecFilter();
                    Rec.SetRange(Kind, Rec.Kind::Order);
                end;
            }
        }
    }

    var
        Other: Record "R11 Kind";
        Ref: RecordRef;
}

page 51700 "R11 Card"
{
    PageType = Card;
    SourceTable = "R11 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(GoWithCall)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    with Others[Src.Pick()] do
                        Rec.SetRange(Flag, true);
                end;
            }
            action(GoWithEmpty)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    with Others[Src.Pick()] do;
                end;
            }
            action(GoObserve)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Spec.Snap('action', Rec);
                end;
            }
            action(GoObservePage)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    PageSpec.Snap('action', Rec);
                end;
            }
            action(GoObserveReport)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    ReportSpec.Snap('action', Rec);
                end;
            }
            action(GoObserveWith)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Spec.SnapWith('action', Rec);
                end;
            }
        }
    }

    var
        Others: array[2] of Record "R11 Other";
        Src: Codeunit "R11 Pick";
        Spec: Codeunit "R11 Spec";
        PageSpec: Page "R11 Page Spec";
        ReportSpec: Report "R11 Report Spec";
}

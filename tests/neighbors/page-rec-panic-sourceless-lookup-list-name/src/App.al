// A page name is no explicit id: Page.Run and Page.RunModal of a sourceless List by its name, handed a record of another table,
// run as main does (the numeric-id controls are in page-rec-panic-sourceless-lookup-list). The qualified-name overload needs runtime 17.
table 50901 "PRN Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50902 "PRN List Unset" { PageType = List; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }

codeunit 50903 "PRN Unset Name"
{
    Subtype = Test;
    var Row: Record "PRN Row"; Act: Action;
    [ModalPageHandler] procedure H(var P: TestPage "PRN List Unset") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalNameRec() begin Act := Page.RunModal('PRN List Unset', Row); Error('MEASURED action=%1', Act); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunNameRec() begin Page.Run('PRN List Unset', Row); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalIdRecControl() begin Act := Page.RunModal(Page::"PRN List Unset", Row); Error('MEASURED action=%1', Act); end;
}

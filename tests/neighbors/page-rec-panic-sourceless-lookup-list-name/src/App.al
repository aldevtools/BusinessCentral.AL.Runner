// A page name is no explicit id: Page.Run and Page.RunModal of a sourceless List by its name, handed a record of another table,
// run as main does (the numeric-id controls are in page-rec-panic-sourceless-lookup-list). The qualified-name overload needs runtime 17.
namespace PRN;
table 50901 "PRN Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50902 "PRN List Unset" { PageType = List; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50904 "PRN List False" { PageType = List; ApplicationArea = All; UsageCategory = None; Editable = false; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }

codeunit 50904 "PRN False Name"
{
    Subtype = Test;
    var Act: Action;
    [ModalPageHandler] procedure HO(var P: TestPage "PRN List False") begin P.OK().Invoke(); end;
    [ModalPageHandler] procedure HC(var P: TestPage "PRN List False") begin P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('HO')]
    procedure False_Name_OK() begin Act := Page.RunModal('PRN.PRN List False'); Error('MEASURED action=%1', Act); end;
    [Test] [HandlerFunctions('HC')]
    procedure False_Name_Cancel() begin Act := Page.RunModal('PRN.PRN List False'); Error('MEASURED action=%1', Act); end;
}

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

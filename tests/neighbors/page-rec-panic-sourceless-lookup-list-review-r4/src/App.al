// Review round 2 of the bot on al-runner pull request 10434: the call shapes next to the cells corpus PR 2024 measured for a
// static Page.Run / Page.RunModal of a List without a source table. One codeunit per test: a panic on main ends its codeunit.
// Each test ends in Error('MEASURED ...') where it returns, so the table shows what the runner answered.
namespace PRQ;
table 50901 "PRQ Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50902 "PRQ Unset" { PageType = List; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50903 "PRQ False" { PageType = List; ApplicationArea = All; UsageCategory = None; Editable = false; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }

// Finding 1: the page by name against by id, the read-only List, no record.
codeunit 50910 "PRQ 50910"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_Id_OK() var Act: Action; begin Act := Page.RunModal(Page::"PRQ False"); Error('MEASURED action=%1', Act); end;
}
codeunit 50911 "PRQ 50911"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_Id_Cancel() var Act: Action; begin Act := Page.RunModal(Page::"PRQ False"); Error('MEASURED action=%1', Act); end;
}
codeunit 50912 "PRQ 50912"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_Name_OK() var Act: Action; begin Act := Page.RunModal('PRQ.PRQ False'); Error('MEASURED action=%1', Act); end;
}
codeunit 50913 "PRQ 50913"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_Name_Cancel() var Act: Action; begin Act := Page.RunModal('PRQ.PRQ False'); Error('MEASURED action=%1', Act); end;
}
codeunit 50914 "PRQ 50914"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_IdVariable_OK() var Act: Action; Id: Integer; begin Id := Page::"PRQ False"; Act := Page.RunModal(Id); Error('MEASURED action=%1', Act); end;
}

// Finding 2: record overloads on the read-only List (and the field argument on both Lists).
codeunit 50915 "PRQ 50915"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_TempRec_OK() var Act: Action; Row: Record "PRQ Row" temporary; begin Act := Page.RunModal(Page::"PRQ False", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50916 "PRQ 50916"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_TempRec_Cancel() var Act: Action; Row: Record "PRQ Row" temporary; begin Act := Page.RunModal(Page::"PRQ False", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50917 "PRQ 50917"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_FilteredRec_OK() var Act: Action; Row: Record "PRQ Row"; begin Row.SetRange(Id, 1); Act := Page.RunModal(Page::"PRQ False", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50918 "PRQ 50918"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.Cancel().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_FilteredRec_Cancel() var Act: Action; Row: Record "PRQ Row"; begin Row.SetRange(Id, 1); Act := Page.RunModal(Page::"PRQ False", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50919 "PRQ 50919"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_VariantRecRef_OK() var Act: Action; Ref: RecordRef; V: Variant; begin Ref.Open(Database::"PRQ Row"); V := Ref; Act := Page.RunModal(Page::"PRQ False", V); Error('MEASURED action=%1', Act); end;
}
codeunit 50920 "PRQ 50920"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_PlainRec_Control() var Act: Action; Row: Record "PRQ Row"; begin Act := Page.RunModal(Page::"PRQ False", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50921 "PRQ 50921"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_PlainRecField_OK() var Act: Action; Row: Record "PRQ Row"; begin Act := Page.RunModal(Page::"PRQ False", Row, Row.Id); Error('MEASURED action=%1', Act); end;
}
codeunit 50922 "PRQ 50922"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ Unset") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_PlainRecField_OK() var Act: Action; Row: Record "PRQ Row"; begin Act := Page.RunModal(Page::"PRQ Unset", Row, Row.Id); Error('MEASURED action=%1', Act); end;
}
codeunit 50923 "PRQ 50923"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ Unset") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_TempRec_OK() var Act: Action; Row: Record "PRQ Row" temporary; begin Act := Page.RunModal(Page::"PRQ Unset", Row); Error('MEASURED action=%1', Act); end;
}

// Finding 3: who closes the page.
codeunit 50924 "PRQ 50924"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin  end;
    [Test] [HandlerFunctions('H')]
    procedure False_Id_HandlerInvokesNothing() var Act: Action; begin Act := Page.RunModal(Page::"PRQ False"); Error('MEASURED action=%1', Act); end;
}
codeunit 50925 "PRQ 50925"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ Unset") begin  end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_Id_HandlerInvokesNothing() var Act: Action; begin Act := Page.RunModal(Page::"PRQ Unset"); Error('MEASURED action=%1', Act); end;
}

// Finding 4: the same fresh Row passed directly and through a Variant.
codeunit 50926 "PRQ 50926"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ Unset") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_RowDirect() var Act: Action; Row: Record "PRQ Row"; begin Act := Page.RunModal(Page::"PRQ Unset", Row); Error('MEASURED action=%1', Act); end;
}
codeunit 50927 "PRQ 50927"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ Unset") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_RowInVariant() var Act: Action; Row: Record "PRQ Row"; V: Variant; begin V := Row; Act := Page.RunModal(Page::"PRQ Unset", V); Error('MEASURED action=%1', Act); end;
}
codeunit 50928 "PRQ 50928"
{
    Subtype = Test;
    [ModalPageHandler] procedure H(var P: TestPage "PRQ False") begin P.OK().Invoke(); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_RowInVariant() var Act: Action; Row: Record "PRQ Row"; V: Variant; begin V := Row; Act := Page.RunModal(Page::"PRQ False", V); Error('MEASURED action=%1', Act); end;
}
codeunit 50929 "PRQ 50929"
{
    Subtype = Test;
    [PageHandler] procedure H(var P: TestPage "PRQ Unset") begin  end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_Run_RowDirect() var Row: Record "PRQ Row"; begin Page.Run(Page::"PRQ Unset", Row); Error('MEASURED returned'); end;
}
codeunit 50930 "PRQ 50930"
{
    Subtype = Test;
    [PageHandler] procedure H(var P: TestPage "PRQ Unset") begin  end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_Run_RowInVariant() var Row: Record "PRQ Row"; V: Variant; begin V := Row; Page.Run(Page::"PRQ Unset", V); Error('MEASURED returned'); end;
}
codeunit 50931 "PRQ 50931"
{
    Subtype = Test;
    [PageHandler] procedure H(var P: TestPage "PRQ False") begin  end;
    [Test] [HandlerFunctions('H')]
    procedure False_Run_RowInVariant() var Row: Record "PRQ Row"; V: Variant; begin V := Row; Page.Run(Page::"PRQ False", V); Error('MEASURED returned'); end;
}

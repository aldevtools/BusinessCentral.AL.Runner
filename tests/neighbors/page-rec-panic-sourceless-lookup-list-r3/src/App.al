// Round 3 of the bot on al-runner pull request 10434: the record handed to a static Page.Run / Page.RunModal of a List by handler
// kind, and the page id as a literal, a variable or a function result (corpus probe "LT R3 Tests", cited in differences.tsv).
// One codeunit per test: a panic on main ends its codeunit. Each test ends in Error('MEASURED ...') where it returns.
// The by-name forms need runtime 17 and live in page-rec-panic-sourceless-lookup-list-name.
namespace PRR;
table 50901 "PRR Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50905 "PRR Src Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50902 "PRR Unset" { PageType = List; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50903 "PRR False" { PageType = List; ApplicationArea = All; UsageCategory = None; Editable = false; layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } } var Txt: Text; }
page 50904 "PRR Src" { PageType = List; ApplicationArea = All; UsageCategory = None; SourceTable = "PRR Src Row"; layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } } } }

codeunit 50910 "PRR 50910"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test]
    procedure Unset_RunModalRec_Const_none() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Unset", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50911 "PRR 50911"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR Unset") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Const_ok() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Unset", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50912 "PRR 50912"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Const_typed() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Unset", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50913 "PRR 50913"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModalRec_Const_ok() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR False", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50914 "PRR 50914"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test]
    procedure Unset_RunRec_Const_none() var Id: Integer; begin asserterror Page.Run(Page::"PRR Unset", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50915 "PRR 50915"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [PageHandler] procedure H(var P: TestPage "PRR Unset") begin end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunRec_Const_pagehandler() var Id: Integer; begin asserterror Page.Run(Page::"PRR Unset", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50916 "PRR 50916"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test]
    procedure Src_RunModalRec_OtherTable_none() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Src", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50917 "PRR 50917"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR Src") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OtherTable_ok() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Src", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50918 "PRR 50918"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Src"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OtherTable_typed() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Src", Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50919 "PRR 50919"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR Src") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OwnTable_ok() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Src", SrcRow); Error('MEASURED action=%1', Act); end;
}
codeunit 50920 "PRR 50920"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR Src") begin P.Cancel().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OwnTable_cancel() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Src", SrcRow); Error('MEASURED action=%1', Act); end;
}
codeunit 50921 "PRR 50921"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Src"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OwnTable_typed() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Src", SrcRow); Error('MEASURED action=%1', Act); end;
}
codeunit 50922 "PRR 50922"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Src"; var Response: Action) begin Response := Action::LookupCancel; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Src"); end;
    [Test] [HandlerFunctions('H')]
    procedure Src_RunModalRec_OwnTable_typedcancel() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Src", SrcRow); Error('MEASURED action=%1', Act); end;
}
codeunit 50923 "PRR 50923"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Const_typed_NoRec() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Unset"); Error('MEASURED action=%1', Act); end;
}
codeunit 50924 "PRR 50924"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupCancel; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Const_typedcancel_NoRec() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Unset"); Error('MEASURED action=%1', Act); end;
}
codeunit 50925 "PRR 50925"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Const_typednone_NoRec() var Id: Integer; begin Act := Page.RunModal(Page::"PRR Unset"); Error('MEASURED action=%1', Act); end;
}
codeunit 50926 "PRR 50926"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test]
    procedure Unset_RunModal_Const_none_NoRec() var Id: Integer; begin asserterror Act := Page.RunModal(Page::"PRR Unset"); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50927 "PRR 50927"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Literal_ok_NoRec() var Id: Integer; begin Act := Page.RunModal(50903); Error('MEASURED action=%1', Act); end;
}
codeunit 50928 "PRR 50928"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.Cancel().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Literal_cancel_NoRec() var Id: Integer; begin Act := Page.RunModal(50903); Error('MEASURED action=%1', Act); end;
}
codeunit 50929 "PRR 50929"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunModalRec_Literal_none() var Id: Integer; begin asserterror Act := Page.RunModal(50903, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50930 "PRR 50930"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunRec_Literal_none() var Id: Integer; begin asserterror Page.Run(50903, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50931 "PRR 50931"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Literal_typed_NoRec() var Id: Integer; begin Act := Page.RunModal(50902); Error('MEASURED action=%1', Act); end;
}
codeunit 50932 "PRR 50932"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Literal_typed() var Id: Integer; begin asserterror Act := Page.RunModal(50902, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50933 "PRR 50933"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Local_ok_NoRec() var Id: Integer; begin Id := Page::"PRR False"; Act := Page.RunModal(Id); Error('MEASURED action=%1', Act); end;
}
codeunit 50934 "PRR 50934"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.Cancel().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Local_cancel_NoRec() var Id: Integer; begin Id := Page::"PRR False"; Act := Page.RunModal(Id); Error('MEASURED action=%1', Act); end;
}
codeunit 50935 "PRR 50935"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunModalRec_Local_none() var Id: Integer; begin Id := Page::"PRR False"; asserterror Act := Page.RunModal(Id, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50936 "PRR 50936"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunRec_Local_none() var Id: Integer; begin Id := Page::"PRR False"; asserterror Page.Run(Id, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50937 "PRR 50937"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Local_typed_NoRec() var Id: Integer; begin Id := Page::"PRR Unset"; Act := Page.RunModal(Id); Error('MEASURED action=%1', Act); end;
}
codeunit 50938 "PRR 50938"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Local_typed() var Id: Integer; begin Id := Page::"PRR Unset"; asserterror Act := Page.RunModal(Id, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50939 "PRR 50939"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Global_ok_NoRec() var Id: Integer; begin GId := Page::"PRR False"; Act := Page.RunModal(GId); Error('MEASURED action=%1', Act); end;
}
codeunit 50940 "PRR 50940"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.Cancel().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Global_cancel_NoRec() var Id: Integer; begin GId := Page::"PRR False"; Act := Page.RunModal(GId); Error('MEASURED action=%1', Act); end;
}
codeunit 50941 "PRR 50941"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunModalRec_Global_none() var Id: Integer; begin GId := Page::"PRR False"; asserterror Act := Page.RunModal(GId, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50942 "PRR 50942"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunRec_Global_none() var Id: Integer; begin GId := Page::"PRR False"; asserterror Page.Run(GId, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50943 "PRR 50943"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Global_typed_NoRec() var Id: Integer; begin GId := Page::"PRR Unset"; Act := Page.RunModal(GId); Error('MEASURED action=%1', Act); end;
}
codeunit 50944 "PRR 50944"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Global_typed() var Id: Integer; begin GId := Page::"PRR Unset"; asserterror Act := Page.RunModal(GId, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50945 "PRR 50945"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Func_ok_NoRec() var Id: Integer; begin Act := Page.RunModal(IdOf()); Error('MEASURED action=%1', Act); end;
}
codeunit 50946 "PRR 50946"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.Cancel().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Func_cancel_NoRec() var Id: Integer; begin Act := Page.RunModal(IdOf()); Error('MEASURED action=%1', Act); end;
}
codeunit 50947 "PRR 50947"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunModalRec_Func_none() var Id: Integer; begin asserterror Act := Page.RunModal(IdOf(), Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50948 "PRR 50948"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunRec_Func_none() var Id: Integer; begin asserterror Page.Run(IdOf(), Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50949 "PRR 50949"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModal_Func_typed_NoRec() var Id: Integer; begin Act := Page.RunModal(IdOf()); Error('MEASURED action=%1', Act); end;
}
codeunit 50950 "PRR 50950"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: Page "PRR Unset"; var Response: Action) begin Response := Action::LookupOK; end;
    procedure IdOf(): Integer begin exit(Page::"PRR Unset"); end;
    [Test] [HandlerFunctions('H')]
    procedure Unset_RunModalRec_Func_typed() var Id: Integer; begin asserterror Act := Page.RunModal(IdOf(), Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}
codeunit 50951 "PRR 50951"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    [ModalPageHandler] procedure H(var P: TestPage "PRR False") begin P.OK().Invoke(); end;
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test] [HandlerFunctions('H')]
    procedure False_RunModal_Expr_ok_NoRec() var Id: Integer; begin Id := Page::"PRR False"; Act := Page.RunModal(Id + 0); Error('MEASURED action=%1', Act); end;
}
codeunit 50952 "PRR 50952"
{
    Subtype = Test;
    var Act: Action; GId: Integer; Row: Record "PRR Row"; SrcRow: Record "PRR Src Row";
    
    procedure IdOf(): Integer begin exit(Page::"PRR False"); end;
    [Test]
    procedure False_RunModalRec_Expr_none() var Id: Integer; begin Id := Page::"PRR False"; asserterror Act := Page.RunModal(Id + 0, Row); Error('MEASURED code=%1', GetLastErrorCode()); end;
}

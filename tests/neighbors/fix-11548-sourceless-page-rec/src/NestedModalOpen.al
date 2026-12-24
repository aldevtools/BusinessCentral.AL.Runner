codeunit 78694 "SPM Arm" { SingleInstance = true; var A: Boolean;
    procedure Arm() begin A := true; end;
    procedure Fire(): Boolean var R: Boolean; begin R := A; A := false; exit(R); end;
    var O: Boolean;
    procedure ArmOpen() begin O := true; end;
    procedure FireOpen(): Boolean var R: Boolean; begin R := O; O := false; exit(R); end; }
page 78695 "SPM Modal" { PageType = Card; layout { area(Content) { part(P; "SPM Part") { ApplicationArea = All; } } } }
page 78696 "SPM Modal Lines" { PageType = ListPart; SourceTable = "SP Line";
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } }
    trigger OnAfterGetRecord() var Arm: Codeunit "SPM Arm"; Trace: Codeunit "SP Trace"; M: TestPage "SPM Modal";
    begin if Arm.FireOpen() then begin Trace.Add('open['); M.OpenView(); M.Close(); Trace.Add(']'); end;
        if Arm.Fire() then begin Trace.Add('modal['); Page.RunModal(Page::"SPM Modal"); Trace.Add(']'); end; end; }
page 78697 "SPM Modal Host" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Modal Lines") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); } } } }
codeunit 78698 "SPM Nested Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('CloseModal')]
    procedure ModalOpenedInsideHostGoToKey()
    var
        Head: Record "SP Head";
        Line: Record "SP Line";
        Trace: Codeunit "SP Trace";
        Arm: Codeunit "SPM Arm";
        H: TestPage "SPM Modal Host";
        i: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        for i := 1 to 3 do begin
            Head."No." := i;
            Head.Insert();
            Line."Head No." := i;
            Line."Line No." := i * 10000;
            Line.Insert();
        end;
        H.OpenView();
        Trace.Take();
        Arm.Arm();
        H.GoToKey(2);
        Error('log=%1', Trace.Take());
    end;

    [ModalPageHandler]
    procedure CloseModal(var M: TestPage "SPM Modal")
    begin
    end;
}

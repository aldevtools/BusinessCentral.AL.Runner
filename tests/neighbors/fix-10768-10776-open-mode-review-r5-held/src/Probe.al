table 50100 "POM Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 50110 "POM VarInt"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarInt';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 7; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Integer;
}
page 50111 "POM VarDec"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarDec';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 2.5; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Decimal;
}
page 50112 "POM VarBool"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarBool';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := true; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Boolean;
}
page 50113 "POM VarDate"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarDate';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 20260102D; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Date;
}
page 50114 "POM VarCode"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarCode';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 'ABC'; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Code[10];
}
page 50115 "POM VarOpt"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarOpt';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := V::Beta; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Option Alpha,Beta;
}
page 50116 "POM VarBig"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarBig';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 9; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: BigInteger;
}
page 50117 "POM VarTxt"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarTxt';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(VF; V) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin V := 'abc'; end; trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end;
    var V: Text[30];
}
page 50130 "POM Live"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap Live';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } field(OtherF; Other) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; Other := 'OTH'; end; trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; Other: Text[30];
}
page 50131 "POM Fld"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap Fld';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } field(OtherF; Other) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; Other := 'OTH'; end; trigger OnNewRecord(BelowxRec: Boolean) begin Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; Other: Text[30];
}
page 50140 "POM DlgTfP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgTfP';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; }  } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Zero: Integer; begin Rec.TestField(Name); end;
    
}
codeunit 50150 "POM Run Tf" { trigger OnRun() var P: TestPage "POM DlgTfP"; begin P.OpenEdit(); end; }
codeunit 50160 "POM Pub Tf"
{
    [IntegrationEvent(false, false, true)] procedure OnAsk() begin end;
    procedure Ask() begin OnAsk(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"POM Pub Tf", 'OnAsk', '', false, false)]
    local procedure Answer() var P: TestPage "POM DlgTfP"; begin P.OpenEdit(); end;
}
page 50141 "POM DlgDivP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgDivP';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; }  } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Zero: Integer; begin Zero := 0; Zero := 1 div Zero; end;
    
}
codeunit 50151 "POM Run Div" { trigger OnRun() var P: TestPage "POM DlgDivP"; begin P.OpenEdit(); end; }
codeunit 50161 "POM Pub Div"
{
    [IntegrationEvent(false, false, true)] procedure OnAsk() begin end;
    procedure Ask() begin OnAsk(); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"POM Pub Div", 'OnAsk', '', false, false)]
    local procedure Answer() var P: TestPage "POM DlgDivP"; begin P.OpenEdit(); end;
}
page 50109 "POM Host" { PageType = Card; ApplicationArea = All; actions { area(Processing) { action(GoVarInt) { ApplicationArea = All; RunObject = page "POM VarInt"; RunPageMode = Create; } action(GoVarDec) { ApplicationArea = All; RunObject = page "POM VarDec"; RunPageMode = Create; } action(GoVarBool) { ApplicationArea = All; RunObject = page "POM VarBool"; RunPageMode = Create; } action(GoVarDate) { ApplicationArea = All; RunObject = page "POM VarDate"; RunPageMode = Create; } action(GoVarCode) { ApplicationArea = All; RunObject = page "POM VarCode"; RunPageMode = Create; } action(GoVarOpt) { ApplicationArea = All; RunObject = page "POM VarOpt"; RunPageMode = Create; } action(GoVarBig) { ApplicationArea = All; RunObject = page "POM VarBig"; RunPageMode = Create; } action(GoVarTxt) { ApplicationArea = All; RunObject = page "POM VarTxt"; RunPageMode = Create; } action(GoLive) { ApplicationArea = All; RunObject = page "POM Live"; RunPageMode = Create; } action(GoFld) { ApplicationArea = All; RunObject = page "POM Fld"; RunPageMode = Create; } } } }
codeunit 50100 "POM Tests"
{
    Subtype = Test;
    var Saw: Text;
    local procedure Clean()
    var Row: Record "POM Row";
    begin
        Saw := ''; Row.DeleteAll(); Commit(); ClearLastError();
    end;
    local procedure S(K: Text; V: Text) begin Saw += K + '=' + V + ';'; end;
    local procedure Readers()
    begin
        S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode());
    end;
    [TryFunction] local procedure TryNum(N: Integer) begin if N = 5 then Error('five'); end;
    [Test]
    procedure V_Int_OE()
    var P: TestPage "POM VarInt";
    begin
        Clean(); P.OpenEdit(); R_VarInt(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarInt')]
    procedure V_Int_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarInt.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Dec_OE()
    var P: TestPage "POM VarDec";
    begin
        Clean(); P.OpenEdit(); R_VarDec(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarDec')]
    procedure V_Dec_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarDec.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Bool_OE()
    var P: TestPage "POM VarBool";
    begin
        Clean(); P.OpenEdit(); R_VarBool(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarBool')]
    procedure V_Bool_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarBool.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Date_OE()
    var P: TestPage "POM VarDate";
    begin
        Clean(); P.OpenEdit(); R_VarDate(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarDate')]
    procedure V_Date_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarDate.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Code_OE()
    var P: TestPage "POM VarCode";
    begin
        Clean(); P.OpenEdit(); R_VarCode(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarCode')]
    procedure V_Code_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarCode.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Opt_OE()
    var P: TestPage "POM VarOpt";
    begin
        Clean(); P.OpenEdit(); R_VarOpt(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarOpt')]
    procedure V_Opt_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarOpt.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Big_OE()
    var P: TestPage "POM VarBig";
    begin
        Clean(); P.OpenEdit(); R_VarBig(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarBig')]
    procedure V_Big_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarBig.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure V_Txt_OE()
    var P: TestPage "POM VarTxt";
    begin
        Clean(); P.OpenEdit(); R_VarTxt(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_VarTxt')]
    procedure V_Txt_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoVarTxt.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure L_OE()
    var P: TestPage "POM Live";
    begin
        Clean(); P.OpenEdit(); R_Live(P); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_Live')]
    procedure L_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoLive.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('H_Fld')]
    procedure F_AC()
    var Host: TestPage "POM Host";
    begin
        Clean(); Host.OpenEdit(); Host.GoFld.Invoke(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure A_Tf()
    begin
        Clean(); asserterror if Codeunit.Run(Codeunit::"POM Run Tf") then; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure U1_Tf()
    var Pub: Codeunit "POM Pub Tf";
    begin
        Clean(); asserterror Pub.Ask(); Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure G1_Tf()
    begin
        Clean(); asserterror if TryNum(Num_Tf()) then; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure U0_Tf()
    var Pub: Codeunit "POM Pub Tf";
    begin
        Clean(); Pub.Ask(); Saw += 'after;'; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure G0_Tf()
    begin
        Clean(); if TryNum(Num_Tf()) then Saw += 'try=true;' else Saw += 'try=false;'; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure A_Div()
    begin
        Clean(); asserterror if Codeunit.Run(Codeunit::"POM Run Div") then; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure U1_Div()
    var Pub: Codeunit "POM Pub Div";
    begin
        Clean(); asserterror Pub.Ask(); Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure G1_Div()
    begin
        Clean(); asserterror if TryNum(Num_Div()) then; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure U0_Div()
    var Pub: Codeunit "POM Pub Div";
    begin
        Clean(); Pub.Ask(); Saw += 'after;'; Readers(); Error('OBS %1', Saw);
    end;
    [Test]
    procedure G0_Div()
    begin
        Clean(); if TryNum(Num_Div()) then Saw += 'try=true;' else Saw += 'try=false;'; Readers(); Error('OBS %1', Saw);
    end;
    local procedure R_VarInt(var P: TestPage "POM VarInt") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarInt(var P: TestPage "POM VarInt") begin R_VarInt(P); end;
    local procedure R_VarDec(var P: TestPage "POM VarDec") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarDec(var P: TestPage "POM VarDec") begin R_VarDec(P); end;
    local procedure R_VarBool(var P: TestPage "POM VarBool") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarBool(var P: TestPage "POM VarBool") begin R_VarBool(P); end;
    local procedure R_VarDate(var P: TestPage "POM VarDate") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarDate(var P: TestPage "POM VarDate") begin R_VarDate(P); end;
    local procedure R_VarCode(var P: TestPage "POM VarCode") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarCode(var P: TestPage "POM VarCode") begin R_VarCode(P); end;
    local procedure R_VarOpt(var P: TestPage "POM VarOpt") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarOpt(var P: TestPage "POM VarOpt") begin R_VarOpt(P); end;
    local procedure R_VarBig(var P: TestPage "POM VarBig") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarBig(var P: TestPage "POM VarBig") begin R_VarBig(P); end;
    local procedure R_VarTxt(var P: TestPage "POM VarTxt") begin S('v', P.VF.Value()); end;
    [ModalPageHandler] procedure H_VarTxt(var P: TestPage "POM VarTxt") begin R_VarTxt(P); end;
    local procedure R_Live(var P: TestPage "POM Live") begin S('note', P.NoteF.Value()); S('oth', P.OtherF.Value()); P.NoteF.SetValue('x'); S('note', P.NoteF.Value()); S('oth', P.OtherF.Value()); end;
    [ModalPageHandler] procedure H_Live(var P: TestPage "POM Live") begin R_Live(P); end;
    [ModalPageHandler] procedure H_Fld(var P: TestPage "POM Fld")
    begin
        S('note', P.NoteF.Value()); P.NameF.SetValue('Typed'); S('name', P.NameF.Value()); S('note', P.NoteF.Value()); S('oth', P.OtherF.Value());
    end;
    local procedure Num_Tf(): Integer var P: TestPage "POM DlgTfP"; begin P.OpenEdit(); exit(1); end;
    local procedure Num_Div(): Integer var P: TestPage "POM DlgDivP"; begin P.OpenEdit(); exit(1); end;
}

table 50100 "POM Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50101 "POM Aux"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50102 "POM Rel"
{
    fields { field(1; "No."; Code[20]) { } field(2; Ref; Code[20]) { TableRelation = "POM Aux"; } }
    keys { key(PK; "No.") { Clustered = true; } }
}
enum 50100 "POM Kind" { value(0; One) { } value(1; Two) { } }
table 50103 "POM Typed"
{
    fields
    {
        field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; FCode; Code[10]) { } field(4; FInt; Integer) { }
        field(5; FBig; BigInteger) { } field(6; FDec; Decimal) { } field(7; FBool; Boolean) { } field(8; FDate; Date) { }
        field(9; FTime; Time) { } field(10; FDT; DateTime) { } field(11; FOpt; Option) { OptionMembers = Alpha,Beta; }
        field(12; FEnum; Enum "POM Kind") { } field(13; FGuid; Guid) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50101 "POM Count"
{
    SingleInstance = true;
    var N: Integer; F: Text;
    procedure Add() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end;
    procedure AddFind(Which: Text) begin F += '[' + Which + ']'; end;
    procedure Finds(): Text begin exit(F); end;
    procedure Reset() begin N := 0; F := ''; end;
}
codeunit 50102 "POM Log"
{
    SingleInstance = true;
    var Saw: Text;
    procedure S(K: Text; V: Variant) begin Saw += K + '=' + Format(V) + ';'; end;
    procedure Get(): Text begin exit(Saw); end;
    procedure Reset() begin Saw := ''; end;
}
page 50111 "POM Dlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POM Row"; Caption = 'Cap';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Aux"; begin Cnt.Add(); Other."No." := 'A'; Other.Insert(); end;
    var Cnt: Codeunit "POM Count";
}
page 50112 "POM Rep"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POM Row"; Caption = 'Cap';
    layout { area(Content) { repeater(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Aux"; begin Cnt.Add(); Other."No." := 'A'; Other.Insert(); end;
    var Cnt: Codeunit "POM Count";
}
page 50113 "POM Nav"
{
    PageType = NavigatePage; ApplicationArea = All; SourceTable = "POM Row"; Caption = 'Cap';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Aux"; begin Cnt.Add(); Other."No." := 'A'; Other.Insert(); end;
    var Cnt: Codeunit "POM Count";
}
page 50132 "POM Launch" { PageType = Card; ApplicationArea = All; layout { area(Content) { group(G) { field(X; X) { ApplicationArea = All; } } } } actions { area(Processing) { action(GoEdit) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = Edit; } action(GoView) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = View; } action(GoDefault) { ApplicationArea = All; RunObject = page "POM Dlg";  } action(GoRepEdit) { ApplicationArea = All; RunObject = page "POM Rep"; RunPageMode = Edit; } action(GoNavEdit) { ApplicationArea = All; RunObject = page "POM Nav"; RunPageMode = Edit; } } } var X: Text; }
codeunit 50100 "POM Tests I"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Sink: Codeunit "POM Log"; Log: Codeunit "POM Log"; Cnt: Codeunit "POM Count";

    local procedure S(K: Text; V: Variant) begin Sink.S(K, V); end;
    local procedure Clean()
    var Row: Record "POM Row"; Typed: Record "POM Typed"; Aux: Record "POM Aux"; Rel: Record "POM Rel";
    begin
        Row.DeleteAll(); Typed.DeleteAll(); Aux.DeleteAll(); Rel.DeleteAll();
        Aux."No." := 'A'; Aux.Insert();
        Commit(); Log.Reset(); Cnt.Reset(); ClearLastError();
    end;    local procedure Readers()
    begin
        S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode());
    end;    local procedure After() var Aux: Record "POM Aux"; Row: Record "POM Row"; begin S('aux', Aux.Count()); S('rows', Row.Count()); end;
    [PageHandler] procedure H_PDlg(var P: TestPage "POM Dlg") begin Sink.S('h', 'PDlg'); end;
    [PageHandler] procedure H_PRep(var P: TestPage "POM Rep") begin Sink.S('h', 'PRep'); end;
    [PageHandler] procedure H_PNav(var P: TestPage "POM Nav") begin Sink.S('h', 'PNav'); end;
    [ModalPageHandler] procedure H_MDlg(var P: TestPage "POM Dlg") begin Sink.S('h', 'MDlg'); end;
    [ModalPageHandler] procedure H_MRep(var P: TestPage "POM Rep") begin Sink.S('h', 'MRep'); end;
    [ModalPageHandler] procedure H_MNav(var P: TestPage "POM Nav") begin Sink.S('h', 'MNav'); end;
    [Test]
    [HandlerFunctions('H_PDlg')]
    procedure PH_Dlg()
    var Pg: Page "POM Dlg";
    begin
        Clean(); asserterror Pg.Run(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_PRep')]
    procedure PH_Rep()
    var Pg: Page "POM Rep";
    begin
        Clean(); asserterror Pg.Run(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_PNav')]
    procedure PH_Nav()
    var Pg: Page "POM Nav";
    begin
        Clean(); asserterror Pg.Run(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure ON_Rep()
    var P: TestPage "POM Rep";
    begin
        Clean(); asserterror P.OpenNew(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure OE_Rep()
    var P: TestPage "POM Rep";
    begin
        Clean(); asserterror P.OpenEdit(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MRep')]
    procedure MH_Rep()
    var Pg: Page "POM Rep";
    begin
        Clean(); asserterror Pg.RunModal(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure ON_Nav()
    var P: TestPage "POM Nav";
    begin
        Clean(); asserterror P.OpenNew(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure OE_Nav()
    var P: TestPage "POM Nav";
    begin
        Clean(); asserterror P.OpenEdit(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MNav')]
    procedure MH_Nav()
    var Pg: Page "POM Nav";
    begin
        Clean(); asserterror Pg.RunModal(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MDlg')]
    procedure AC_GoEdit()
    var L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.GoEdit.Invoke(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MDlg')]
    procedure AC_GoView()
    var L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.GoView.Invoke(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MDlg')]
    procedure AC_GoDefault()
    var L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.GoDefault.Invoke(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MRep')]
    procedure AC_GoRepEdit()
    var L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.GoRepEdit.Invoke(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    [HandlerFunctions('H_MNav')]
    procedure AC_GoNavEdit()
    var L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.GoNavEdit.Invoke(); S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_BeforeAssign()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin I := 1; P.OpenEdit(); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_BeforeRead()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin if Aux.FindFirst() then; P.OpenEdit(); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_After()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterError()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); Error('boom'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterRead()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); if Aux.FindFirst() then; S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterReadOther()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); if Row.FindFirst() then; S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterWrite()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); Row."No." := 'R9'; Row.Insert(); S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterClose()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); P.Close(); S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
    [Test]
    procedure MS_AfterSet()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin P.OpenEdit(); P.NameF.SetValue('v'); S('after', 'x'); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
}
page 50140 "POM Card" { PageType = Card; ApplicationArea = All; SourceTable = "POM Row"; layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } } trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Aux"; begin Other."No." := 'A'; Other.Insert(); end; }
page 50141 "POM Ml" { PageType = StandardDialog; ApplicationArea = All; SourceTable = "POM Row"; CaptionML = ENU = 'Cap En', DEU = 'Cap De'; layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } } trigger OnNewRecord(BelowxRec: Boolean) begin Rec.TestField(Name); end; }
page 50142 "POM Enum" { PageType = StandardDialog; ApplicationArea = All; SourceTable = "POM Typed"; layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(E; Rec.FEnum) { ApplicationArea = All; } } } } trigger OnNewRecord(BelowxRec: Boolean) begin Error('boom'); end; }
codeunit 50141 "POM Extra Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "POM Row"; Typed: Record "POM Typed"; Aux: Record "POM Aux";
    begin
        Row.DeleteAll(); Typed.DeleteAll(); Aux.DeleteAll(); Aux."No." := 'A'; Aux.Insert(); Commit(); ClearLastError();
    end;

    [Test]
    procedure NotADialog_Card()
    var P: TestPage "POM Card";
    begin
        Clean(); asserterror P.OpenNew(); Error('OBS %1|%2', GetLastErrorText(), GetLastErrorCode());
    end;
    [Test]
    procedure PendingBeforeTheBody()
    var P: TestPage "POM Dlg"; Aux: Record "POM Aux";
    begin
        Clean(); Aux."No." := 'A'; Aux.Insert(); asserterror P.OpenEdit(); Error('OBS %1|%2', GetLastErrorText(), GetLastErrorCode());
    end;
    [Test]
    procedure CaptionML_Abort()
    var P: TestPage "POM Ml";
    begin
        Clean(); asserterror P.OpenNew(); Error('OBS %1|%2', GetLastErrorText(), GetLastErrorCode());
    end;
    [Test]
    procedure HeldEnum()
    var P: TestPage "POM Enum";
    begin
        Clean(); P.OpenNew(); Error('OBS [%1]', P.E.Value());
    end;
}


// MS_BeforeWrite has its own codeunit: on main a refused test of `POM Tests I` flags the tests that run after it.
codeunit 50143 "POM Tests W"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Sink: Codeunit "POM Log"; Log: Codeunit "POM Log"; Cnt: Codeunit "POM Count";

    local procedure S(K: Text; V: Variant) begin Sink.S(K, V); end;
    local procedure Clean()
    var Row: Record "POM Row"; Typed: Record "POM Typed"; Aux: Record "POM Aux"; Rel: Record "POM Rel";
    begin
        Row.DeleteAll(); Typed.DeleteAll(); Aux.DeleteAll(); Rel.DeleteAll();
        Aux."No." := 'A'; Aux.Insert();
        Commit(); Log.Reset(); Cnt.Reset(); ClearLastError();
    end;    local procedure Readers()
    begin
        S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode());
    end;    local procedure After() var Aux: Record "POM Aux"; Row: Record "POM Row"; begin S('aux', Aux.Count()); S('rows', Row.Count()); end;
    [Test]
    procedure MS_BeforeWrite()
    var P: TestPage "POM Dlg"; Row: Record "POM Row"; Aux: Record "POM Aux"; I: Integer;
    begin
        Clean(); asserterror begin Row."No." := 'R9'; Row.Insert(); P.OpenEdit(); end; S('ret', 'ae');
        Readers(); S('n', Cnt.Get()); After();
        Error('OBS %1', Log.Get());
    end;
}

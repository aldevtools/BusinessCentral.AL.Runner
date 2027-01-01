// Neighbor shapes of round 8: XML read of an unfinished root tag by form, a failed relation check in OnNewRecord by relation
// shape and route, and a held error of a dialog by opener. Each test ends in Error('OBS ...').
table 50100 "POM Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Alt; Code[20]) { }
        field(3; Flag; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50101 "POM Aux"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; B; Blob) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50102 "POM Grp"
{
    fields
    {
        field(1; Grp; Code[20]) { }
        field(2; "No."; Code[20]) { }
    }
    keys { key(PK; Grp, "No.") { Clustered = true; } }
}
table 50103 "POM Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; ByAlt; Code[20]) { TableRelation = "POM Tgt".Alt; }
        field(4; ByWhere; Code[20]) { TableRelation = "POM Tgt"."No." where(Flag = const(true)); }
        field(5; Grp; Code[20]) { }
        field(6; ByCover; Code[20]) { TableRelation = "POM Grp"."No." where(Grp = field(Grp)); }
        // Shapes no cell on BC measures: the head keeps main's answer.
        field(7; ByMulti; Code[20]) { TableRelation = "POM Tgt"."No." where(Flag = const(true), Alt = const('')); }
        field(8; ByIf; Code[20]) { TableRelation = if (Name = const('x')) "POM Aux"."No." else "POM Tgt".Alt; }
        field(9; ByComp; Code[20]) { TableRelation = "POM Grp"."No."; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50104 "POM Host Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 50105 "POM Trig"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert()
    var
        State: Codeunit "POM State";
    begin
        Page.Run(Page::"POM Dlg");
        State.S('after', 'Ran');
    end;
}
codeunit 50101 "POM State"
{
    SingleInstance = true;
    var
        Saw: Text;
        Cls: Text;

    procedure Init(C: Text)
    begin
        Saw := '';
        Cls := C;
    end;

    procedure S(K: Text; V: Text)
    begin
        Saw += K + '=' + V + ';';
    end;

    procedure Readers()
    begin
        S('code', GetLastErrorCode());
        S('text', GetLastErrorText());
        // The runner refuses this reader for a failed relation check, so its classes compare code and text only.
        if not (Cls in ['Alt', 'Where', 'Cover', 'Multi', 'If', 'Comp']) then
            S('textx', GetLastErrorText(true));
    end;

    procedure Get(): Text
    begin
        exit(Saw);
    end;

    procedure Act(var Rec: Record "POM Row")
    var
        Aux: Record "POM Aux";
    begin
        S('new', 'Ran');
        case Cls of
            'Err':
                Error('boom');
            'Find':
                Aux.FindFirst();
            'Get':
                Aux.Get('MISSING');
            'SetE':
                Aux.FindSet();
            'LastE':
                Aux.FindLast();
            'Filt':
                begin
                    Aux.SetRange("No.", 'NONE');
                    Aux.FindFirst();
                end;
            'Alt':
                Rec.Validate(ByAlt, 'NOPE');
            'Where':
                Rec.Validate(ByWhere, 'OFF');
            'Cover':
                Rec.Validate(ByCover, 'NOPE');
            'Multi':
                Rec.Validate(ByMulti, 'NOPE');
            'If':
                Rec.Validate(ByIf, 'NOPE');
            'Comp':
                Rec.Validate(ByComp, 'NOPE');
        end;
    end;
}
page 50100 "POM Dlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap Dlg';
    layout { area(Content) { field(NameF; Rec.Name) { ApplicationArea = All; } } }
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        State: Codeunit "POM State";
    begin
        State.Act(Rec);
    end;
}
page 50110 "POM Dlg List"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap Dlg List';
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(NameF; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        State: Codeunit "POM State";
    begin
        State.Act(Rec);
    end;
}
page 50101 "POM Launch"
{
    PageType = Card;
    ApplicationArea = All;
    layout { area(Content) { field(X; X) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Cr) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = Create; }
            action(CrList) { ApplicationArea = All; RunObject = page "POM Dlg List"; RunPageMode = Create; }
            action(Ed) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = Edit; }
        }
    }
    var
        X: Integer;
}
page 50102 "POM Host"
{
    PageType = Card;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(Drill; Y)
            {
                ApplicationArea = All;
                Editable = false;
                trigger OnDrillDown()
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
            field(Look; Z)
            {
                ApplicationArea = All;
                trigger OnLookup(var Text: Text): Boolean
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
            field(Assist; W)
            {
                ApplicationArea = All;
                trigger OnAssistEdit()
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Plain)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
        }
    }
    var
        Y: Integer;
        Z: Text;
        W: Text;
}
page 50103 "POM Host Open"
{
    PageType = Card;
    ApplicationArea = All;
    layout { area(Content) { field(X; X) { ApplicationArea = All; } } }
    var
        X: Integer;

    trigger OnOpenPage()
    var
        State: Codeunit "POM State";
    begin
        Page.Run(Page::"POM Dlg");
        State.S('after', 'Ran');
    end;
}
page 50105 "POM Host Rec"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "POM Host Row";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    var
        State: Codeunit "POM State";
    begin
        Page.Run(Page::"POM Dlg");
        State.S('after', 'Ran');
    end;
}
page 50107 "POM Host Val"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "POM Host Row";
    layout
    {
        area(Content)
        {
            field(Val; X)
            {
                ApplicationArea = All;
                trigger OnValidate()
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
        }
    }
    var
        X: Integer;
}
report 50100 "POM Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        State: Codeunit "POM State";
    begin
        Page.Run(Page::"POM Dlg");
        State.S('after', 'Ran');
    end;
}
codeunit 50100 "POM Dlg Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "POM State";

    local procedure Start(Cls: Text)
    var
        R: Record "POM Row";
        Aux: Record "POM Aux";
        H: Record "POM Host Row";
        T: Record "POM Tgt";
        Tr: Record "POM Trig";
    begin
        R.DeleteAll();
        Aux.DeleteAll();
        H.DeleteAll();
        T.DeleteAll();
        Tr.DeleteAll();
        H."No." := 'A';
        H.Insert();
        T."No." := 'OFF';
        T.Insert();
        if Cls = 'Filt' then begin
            Aux."No." := 'THERE';
            Aux.Insert();
        end;
        Commit();
        ClearLastError();
        State.Init(Cls);
    end;

    local procedure Finish()
    begin
        State.Readers();
        Error('OBS %1', State.Get());
    end;

    [PageHandler]
    procedure HP(var P: TestPage "POM Dlg")
    begin
        State.S('hnd', 'Ran');
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
    end;

    [ModalPageHandler]
    procedure HM(var P: TestPage "POM Dlg")
    begin
        State.S('hnd', 'Ran');
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
    end;

    [ModalPageHandler]
    procedure HML(var P: TestPage "POM Dlg List")
    begin
        State.S('hnd', 'Ran');
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
    end;

    local procedure OpenOne()
    var
        P: TestPage "POM Dlg";
    begin
        P.OpenEdit();
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
        P.Close();
    end;

    local procedure OpenList()
    var
        P: TestPage "POM Dlg List";
    begin
        P.OpenEdit();
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
        P.Close();
    end;

    [TryFunction]
    local procedure TryCreate(var L: TestPage "POM Launch"; List: Boolean)
    begin
        if List then
            L.CrList.Invoke()
        else
            L.Cr.Invoke();
    end;

    local procedure Create(List: Boolean)
    var
        L: TestPage "POM Launch";
    begin
        L.OpenEdit();
        State.S('ok', Format(TryCreate(L, List)));
    end;

    [Test]
    procedure Alt_Open()
    begin
        Start('Alt');
        OpenOne();
        Finish();
    end;

    [Test]
    procedure Alt_OpenList()
    begin
        Start('Alt');
        OpenList();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure Alt_Create()
    begin
        Start('Alt');
        Create(false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HML')]
    procedure Alt_CreateList()
    begin
        Start('Alt');
        Create(true);
        Finish();
    end;

    [Test]
    procedure Where_Open()
    begin
        Start('Where');
        OpenOne();
        Finish();
    end;

    [Test]
    procedure Where_OpenList()
    begin
        Start('Where');
        OpenList();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure Where_Create()
    begin
        Start('Where');
        Create(false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HML')]
    procedure Where_CreateList()
    begin
        Start('Where');
        Create(true);
        Finish();
    end;

    [Test]
    procedure Cover_Open()
    begin
        Start('Cover');
        OpenOne();
        Finish();
    end;

    [Test]
    procedure Cover_OpenList()
    begin
        Start('Cover');
        OpenList();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure Cover_Create()
    begin
        Start('Cover');
        Create(false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HML')]
    procedure Cover_CreateList()
    begin
        Start('Cover');
        Create(true);
        Finish();
    end;

    [Test]
    procedure Multi_Open()
    begin
        Start('Multi');
        OpenOne();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure Multi_Create()
    begin
        Start('Multi');
        Create(false);
        Finish();
    end;

    [Test]
    procedure If_Open()
    begin
        Start('If');
        OpenOne();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure If_Create()
    begin
        Start('If');
        Create(false);
        Finish();
    end;

    [Test]
    procedure Comp_Open()
    begin
        Start('Comp');
        OpenOne();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure Comp_Create()
    begin
        Start('Comp');
        Create(false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Action()
    var
        H: TestPage "POM Host";
    begin
        Start('Err');
        H.OpenEdit();
        H.Plain.Invoke();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Action()
    var
        H: TestPage "POM Host";
    begin
        Start('Find');
        H.OpenEdit();
        H.Plain.Invoke();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Validate()
    var
        H: TestPage "POM Host Val";
    begin
        Start('Err');
        H.OpenEdit();
        H.Val.SetValue(1);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Validate()
    var
        H: TestPage "POM Host Val";
    begin
        Start('Find');
        H.OpenEdit();
        H.Val.SetValue(1);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Report()
    begin
        Start('Err');
        Report.Run(Report::"POM Rep", false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Report()
    begin
        Start('Find');
        Report.Run(Report::"POM Rep", false);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Table()
    var
        Tr: Record "POM Trig";
    begin
        Start('Err');
        Tr."No." := 'A';
        Tr.Insert(true);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Table()
    var
        Tr: Record "POM Trig";
    begin
        Start('Find');
        Tr."No." := 'A';
        Tr.Insert(true);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_OnOpen()
    var
        H: TestPage "POM Host Open";
    begin
        Start('Err');
        H.OpenEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_OnOpen()
    var
        H: TestPage "POM Host Open";
    begin
        Start('Find');
        H.OpenEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Drill()
    var
        H: TestPage "POM Host";
    begin
        Start('Err');
        H.OpenEdit();
        H.Drill.Drilldown();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Drill()
    var
        H: TestPage "POM Host";
    begin
        Start('Find');
        H.OpenEdit();
        H.Drill.Drilldown();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Lookup()
    var
        H: TestPage "POM Host";
    begin
        Start('Err');
        H.OpenEdit();
        H.Look.Lookup();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Lookup()
    var
        H: TestPage "POM Host";
    begin
        Start('Find');
        H.OpenEdit();
        H.Look.Lookup();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_Assist()
    var
        H: TestPage "POM Host";
    begin
        Start('Err');
        H.OpenEdit();
        H.Assist.AssistEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_Assist()
    var
        H: TestPage "POM Host";
    begin
        Start('Find');
        H.OpenEdit();
        H.Assist.AssistEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Err_AfterGet()
    var
        H: TestPage "POM Host Rec";
    begin
        Start('Err');
        H.OpenEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Find_AfterGet()
    var
        H: TestPage "POM Host Rec";
    begin
        Start('Find');
        H.OpenEdit();
        Finish();
    end;

    // A method that finds no row from each opener: Get of a missing row, FindFirst with a filter on a table with a row.
    [Test] [HandlerFunctions('HP')] procedure Get_Action() var H: TestPage "POM Host"; begin Start('Get'); H.OpenEdit(); H.Plain.Invoke(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Action() var H: TestPage "POM Host"; begin Start('Filt'); H.OpenEdit(); H.Plain.Invoke(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Validate() var H: TestPage "POM Host Val"; begin Start('Get'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Validate() var H: TestPage "POM Host Val"; begin Start('Filt'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Err_Val0() var H: TestPage "POM Host Val0"; begin Start('Err'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Val0() var H: TestPage "POM Host Val0"; begin Start('Get'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Val0() var H: TestPage "POM Host Val0"; begin Start('Filt'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Find_Val0() var H: TestPage "POM Host Val0"; begin Start('Find'); H.OpenEdit(); H.Val.SetValue(1); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Report() begin Start('Get'); Report.Run(Report::"POM Rep", false); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Report() begin Start('Filt'); Report.Run(Report::"POM Rep", false); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Table() var Tr: Record "POM Trig"; begin Start('Get'); Tr."No." := 'A'; Tr.Insert(true); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Table() var Tr: Record "POM Trig"; begin Start('Filt'); Tr."No." := 'A'; Tr.Insert(true); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_OnOpen() var H: TestPage "POM Host Open"; begin Start('Get'); H.OpenEdit(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_OnOpen() var H: TestPage "POM Host Open"; begin Start('Filt'); H.OpenEdit(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Drill() var H: TestPage "POM Host"; begin Start('Get'); H.OpenEdit(); H.Drill.Drilldown(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Drill() var H: TestPage "POM Host"; begin Start('Filt'); H.OpenEdit(); H.Drill.Drilldown(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Lookup() var H: TestPage "POM Host"; begin Start('Get'); H.OpenEdit(); H.Look.Lookup(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Lookup() var H: TestPage "POM Host"; begin Start('Filt'); H.OpenEdit(); H.Look.Lookup(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Assist() var H: TestPage "POM Host"; begin Start('Get'); H.OpenEdit(); H.Assist.AssistEdit(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_Assist() var H: TestPage "POM Host"; begin Start('Filt'); H.OpenEdit(); H.Assist.AssistEdit(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_AfterGet() var H: TestPage "POM Host Rec"; begin Start('Get'); H.OpenEdit(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Filt_AfterGet() var H: TestPage "POM Host Rec"; begin Start('Filt'); H.OpenEdit(); Finish(); end;

    // A find on an empty table by route of the open.
    [Test] procedure Find_Open() begin Start('Find'); OpenOne(); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Find_Create() begin Start('Find'); Create(false); Finish(); end;
    [Test] [HandlerFunctions('HML')] procedure Find_CreateList() begin Start('Find'); Create(true); Finish(); end;
    [Test] procedure SetE_Open() begin Start('SetE'); OpenOne(); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure SetE_Create() begin Start('SetE'); Create(false); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure SetE_Action() var H: TestPage "POM Host"; begin Start('SetE'); H.OpenEdit(); H.Plain.Invoke(); Finish(); end;
    [Test] procedure LastE_Open() begin Start('LastE'); OpenOne(); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure LastE_Create() begin Start('LastE'); Create(false); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure LastE_Action() var H: TestPage "POM Host"; begin Start('LastE'); H.OpenEdit(); H.Plain.Invoke(); Finish(); end;
    [Test] procedure Get_Open() begin Start('Get'); OpenOne(); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Get_Create() begin Start('Get'); Create(false); Finish(); end;
    [Test] [HandlerFunctions('HML')] procedure Get_CreateList() begin Start('Get'); Create(true); Finish(); end;
    [Test] procedure Get_Trap() var P: TestPage "POM Dlg"; begin Start('Get'); P.Trap(); Page.Run(Page::"POM Dlg"); State.S('after', 'Ran'); State.S('name', P.NameF.Value()); P.Close(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Get_Run() begin Start('Get'); Page.Run(Page::"POM Dlg"); State.S('after', 'Ran'); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Get_Modal() begin Start('Get'); Page.RunModal(Page::"POM Dlg"); State.S('after', 'Ran'); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Get_Edit() var L: TestPage "POM Launch"; begin Start('Get'); L.OpenEdit(); L.Ed.Invoke(); Finish(); end;
    [Test] procedure Find_Trap() var P: TestPage "POM Dlg"; begin Start('Find'); P.Trap(); Page.Run(Page::"POM Dlg"); State.S('after', 'Ran'); State.S('name', P.NameF.Value()); P.Close(); Finish(); end;
    [Test] [HandlerFunctions('HP')] procedure Find_Run() begin Start('Find'); Page.Run(Page::"POM Dlg"); State.S('after', 'Ran'); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Find_Modal() begin Start('Find'); Page.RunModal(Page::"POM Dlg"); State.S('after', 'Ran'); Finish(); end;
    [Test] [HandlerFunctions('HM')] procedure Find_Edit() var L: TestPage "POM Launch"; begin Start('Find'); L.OpenEdit(); L.Ed.Invoke(); Finish(); end;
}
page 50108 "POM Host Val0"
{
    PageType = Card;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(Val; X)
            {
                ApplicationArea = All;
                trigger OnValidate()
                var
                    State: Codeunit "POM State";
                begin
                    Page.Run(Page::"POM Dlg");
                    State.S('after', 'Ran');
                end;
            }
        }
    }
    var
        X: Integer;
}
codeunit 50102 "POM Xml Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Names(var L: List of [Text])
    begin
        L.Add('<a');
        L.Add('<ab');
        L.Add('<A');
        L.Add('<Root');
        L.Add('<abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz');
    end;

    local procedure Saw(Name: Text; var Out: Text)
    begin
        Out += Name + ' => ' + GetLastErrorCode() + '|' + GetLastErrorText() + ';';
        ClearLastError();
    end;

    [Test]
    procedure Xml_Text()
    var
        L: List of [Text];
        N: Text;
        Out: Text;
        D: XmlDocument;
    begin
        Names(L);
        foreach N in L do begin
            ClearLastError();
            asserterror XmlDocument.ReadFrom(N, D);
            Saw(N, Out);
        end;
        Error('OBS %1', Out);
    end;

    [Test]
    procedure Xml_Options()
    var
        L: List of [Text];
        N: Text;
        Out: Text;
        D: XmlDocument;
        O: XmlReadOptions;
    begin
        Names(L);
        foreach N in L do begin
            ClearLastError();
            asserterror XmlDocument.ReadFrom(N, O, D);
            Saw(N, Out);
        end;
        Error('OBS %1', Out);
    end;

    [Test]
    procedure Xml_Stream()
    var
        L: List of [Text];
        N: Text;
        Out: Text;
        D: XmlDocument;
        Tmp: Record "POM Aux";
        OS: OutStream;
        IS: InStream;
    begin
        Names(L);
        foreach N in L do begin
            Clear(Tmp);
            Tmp.B.CreateOutStream(OS, TextEncoding::UTF8);
            OS.WriteText(N);
            Tmp.B.CreateInStream(IS, TextEncoding::UTF8);
            ClearLastError();
            asserterror XmlDocument.ReadFrom(IS, D);
            Saw(N, Out);
        end;
        Error('OBS %1', Out);
    end;
}

// Neighbor shapes of round 7: errors at a dialog's open by class, route and opening frame. Each test ends in Error('OBS ...').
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
table 50102 "POM Host Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50101 "POM State"
{
    SingleInstance = true;
    var
        Saw: Text;
        Cls: Text;
        Writes: Boolean;

    procedure Init(C: Text; W: Boolean)
    begin
        Saw := '';
        Cls := C;
        Writes := W;
    end;

    procedure S(K: Text; V: Text)
    begin
        Saw += K + '=' + V + ';';
    end;

    procedure Readers()
    begin
        S('code', GetLastErrorCode());
        S('text', GetLastErrorText());
        S('textx', GetLastErrorText(true));
    end;

    procedure Get(): Text
    begin
        exit(Saw);
    end;

    procedure Act(var Rec: Record "POM Row")
    var
        Aux: Record "POM Aux";
        L: List of [Integer];
        I: Integer;
    begin
        if Writes then begin
            Aux."No." := 'W';
            Aux.Insert();
        end;
        case Cls of
            'Err':
                Error('boom');
            'List':
                I := L.Get(5);
            'Tf':
                Rec.TestField(Name);
            'Mod':
                begin
                    Aux."No." := 'NOPE';
                    Aux.Modify();
                end;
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
page 50101 "POM Launch"
{
    PageType = Card;
    ApplicationArea = All;
    layout { area(Content) { field(X; X) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Vw) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = View; }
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
            field(Val; X)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Page.Run(Page::"POM Dlg");
                end;
            }
            field(Drill; Y)
            {
                ApplicationArea = All;
                Editable = false;
                trigger OnDrillDown()
                begin
                    Page.Run(Page::"POM Dlg");
                end;
            }
            field(Look; Z)
            {
                ApplicationArea = All;
                trigger OnLookup(var Text: Text): Boolean
                begin
                    Page.Run(Page::"POM Dlg");
                end;
            }
            field(Assist; W)
            {
                ApplicationArea = All;
                trigger OnAssistEdit()
                begin
                    Page.Run(Page::"POM Dlg");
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
                begin
                    Page.Run(Page::"POM Dlg");
                end;
            }
            action(Same)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    State: Codeunit "POM State";
                begin
                    asserterror Page.Run(Page::"POM Dlg");
                    State.Readers();
                end;
            }
        }
    }
    var
        X: Integer;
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
    begin
        Page.Run(Page::"POM Dlg");
    end;
}
page 50104 "POM Host Close"
{
    PageType = Card;
    ApplicationArea = All;
    layout { area(Content) { field(X; X) { ApplicationArea = All; } } }
    var
        X: Integer;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Page.Run(Page::"POM Dlg");
        exit(true);
    end;
}
page 50105 "POM Host Rec"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "POM Host Row";
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    trigger OnAfterGetRecord()
    begin
        Page.Run(Page::"POM Dlg");
    end;
}
page 50106 "POM Bare"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    layout { area(Content) { field(NameF; Rec.Name) { ApplicationArea = All; } } }
}
codeunit 50100 "POM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "POM State";

    local procedure Start(Cls: Text; W: Boolean)
    var
        R: Record "POM Row";
        Aux: Record "POM Aux";
        H: Record "POM Host Row";
    begin
        R.DeleteAll();
        Aux.DeleteAll();
        H.DeleteAll();
        H."No." := 'A';
        H.Insert();
        Commit();
        ClearLastError();
        State.Init(Cls, W);
    end;

    local procedure Finish()
    var
        Aux: Record "POM Aux";
    begin
        State.Readers();
        State.S('aux', Format(Aux.Count()));
        Error('OBS %1', State.Get());
    end;

    [PageHandler]
    procedure HP(var P: TestPage "POM Dlg")
    begin
        State.S('hnd', 'Ran');
    end;

    [ModalPageHandler]
    procedure HM(var P: TestPage "POM Dlg")
    begin
        State.S('hnd', 'Ran');
        State.S('name', P.NameF.Value());
        State.S('nameE', Format(P.NameF.Editable()));
    end;

    local procedure Open()
    var
        P: TestPage "POM Dlg";
    begin
        P.OpenEdit();
        State.S('name', P.NameF.Value());
        P.Close();
    end;

    local procedure Act()
    var
        L: TestPage "POM Launch";
    begin
        L.OpenEdit();
        L.Vw.Invoke();
    end;

    // The three tests that keep main's answer run first: main refuses PT_Same and marks every test after it.
    [Test]
    procedure EmptyDialog_NoBody_Value()
    var
        P: TestPage "POM Bare";
    begin
        Start('', false);
        P.OpenEdit();
        State.S('v', P.NameF.Value());
        P.Close();
        if State.Get() <> 'v=;' then
            Error('OBS %1', State.Get());
    end;

    [Test]
    procedure EmptyDialog_NoBody_Set()
    var
        P: TestPage "POM Bare";
    begin
        Start('', false);
        P.OpenEdit();
        P.NameF.SetValue('Typed');
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_QueryClose()
    var
        H: TestPage "POM Host Close";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Close();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure EV_List()
    begin
        Start('List', false);
        Act();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure EV_Tf()
    begin
        Start('Tf', false);
        asserterror Act();
        Finish();
    end;

    [Test]
    procedure OE_W_Err()
    begin
        Start('Err', true);
        Open();
        Finish();
    end;

    [Test]
    procedure OE_Mod()
    begin
        Start('Mod', false);
        Open();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HM')]
    procedure MH_W_Err()
    begin
        Start('Err', true);
        Page.RunModal(Page::"POM Dlg");
        Finish();
    end;

    [Test]
    procedure TR_W_Err()
    var
        P: TestPage "POM Dlg";
    begin
        Start('Err', true);
        P.Trap();
        Page.Run(Page::"POM Dlg");
        P.Close();
        Finish();
    end;

    [Test]
    procedure PlainProcedure_Asserterror()
    begin
        Start('Tf', false);
        asserterror Open();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Plain()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Plain.Invoke();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Same()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        H.Same.Invoke();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Validate()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Val.SetValue(1);
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Drill()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Drill.Drilldown();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Lookup()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Look.Lookup();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_Assist()
    var
        H: TestPage "POM Host";
    begin
        Start('Tf', false);
        H.OpenEdit();
        asserterror H.Assist.AssistEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_OnOpen()
    var
        H: TestPage "POM Host Open";
    begin
        Start('Tf', false);
        asserterror H.OpenEdit();
        Finish();
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure PT_AfterGet()
    var
        H: TestPage "POM Host Rec";
    begin
        Start('Tf', false);
        asserterror H.OpenView();
        Finish();
    end;

    // Last: main refuses this one and marks every test that runs after it.
    [Test]
    procedure XmlUnfinishedRootTag()
    var
        XD: XmlDocument;
    begin
        Start('', false);
        asserterror XmlDocument.ReadFrom('<a', XD);
        Error('OBS code=%1;text=%2', GetLastErrorCode(), GetLastErrorText());
    end;
}

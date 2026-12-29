table 78920 "NB1 Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 78921 "NB1 Log"
{
    SingleInstance = true;

    var
        T: Text;
        Cell: Integer;

    procedure Start(NewCell: Integer)
    begin
        T := '';
        Cell := NewCell;
    end;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Get(): Text
    begin
        exit(T);
    end;

    procedure CurrCell(): Integer
    begin
        exit(Cell);
    end;
}

codeunit 78922 "NB1 Pub"
{
    procedure Raise(Tag: Text)
    var
        Log: Codeunit "NB1 Log";
    begin
        Log.Add(Tag);
        OnRaise();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaise()
    begin
    end;
}

codeunit 78923 "NB1 Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyCell: Integer;

    procedure SetCell(NewCell: Integer)
    begin
        MyCell := NewCell;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB1 Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise()
    var
        Log: Codeunit "NB1 Log";
    begin
        if MyCell = Log.CurrCell() then
            Log.Add('SUB');
    end;
}

codeunit 78924 "NB1 Holder"
{
    var
        Sub: Codeunit "NB1 Sub";

    procedure Hold()
    var
        Log: Codeunit "NB1 Log";
    begin
        Sub.SetCell(Log.CurrCell());
        BindSubscription(Sub);
    end;
}

page 78920 "NB1 Open Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;
}

page 78921 "NB1 Open List"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;
}

page 78922 "NB1 Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Bind)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Holder.Hold();
                end;
            }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    procedure Hold()
    begin
        Holder.Hold();
    end;
}

page 78923 "NB1 List"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Bind)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Holder.Hold();
                end;
            }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    procedure Hold()
    begin
        Holder.Hold();
    end;
}

page 78924 "NB1 Wizard"
{
    PageType = NavigatePage;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    procedure Hold()
    begin
        Holder.Hold();
    end;
}

page 78925 "NB1 Open Wizard"
{
    PageType = NavigatePage;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "NB1 Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    var
        Holder: Codeunit "NB1 Holder";

    trigger OnOpenPage()
    begin
        Holder.Hold();
    end;
}

codeunit 78930 "NB1 Tests"
{
    Subtype = Test;

    var
        Fail: Boolean;

    local procedure Start(Cell: Integer; var Row: Record "NB1 Row")
    var
        Log: Codeunit "NB1 Log";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Start(Cell);
        Fail := false;
    end;

    local procedure Raise(Tag: Text)
    var
        Pub: Codeunit "NB1 Pub";
    begin
        Pub.Raise(Tag);
    end;

    // What BC 28 minor 5 logged for each cell; 17 is not measured and stays refused.
    local procedure Report()
    var
        Log: Codeunit "NB1 Log";
        Expected: Text;
    begin
        case Log.CurrCell() of
            1, 2:
                Expected := 'open;SUB;after;cleared;';
            3, 4:
                Expected := 'unbound;open;SUB;after;cleared;';
            5:
                Expected := 'held;SUB;open;SUB;after;cleared;';
            11:
                Expected := 'held;SUB;ran;open;after;cleared;gone;';
            12:
                Expected := 'held;SUB;ran;SUB;open;SUB;after;cleared;gone;';
            13:
                Expected := 'held;SUB;ran;open;after;cleared;';
            14:
                Expected := 'held;SUB;open;after;cleared;';
            15:
                Expected := 'held;SUB;open;SUB;after;cleared;';
            16:
                Expected := 'open;SUB;after;';
            17:
                Expected := 'held;SUB;open;after;cleared;';
        end;
        if Log.Get() <> Expected then
            Error('GOT %1', Log.Get());
    end;

    [Test]
    [HandlerFunctions('CardRaisingHandler')]
    procedure B7_Card_HandlerError_NoEventBeforeTrap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Card";
        P: Page "NB1 Card";
    begin
        Start(17, Row);
        P.Hold();
        Raise('held');
        Commit();
        Fail := true;
        asserterror P.Run();
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure A1_Card_OnOpen_RunRec_Trap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Open Card";
    begin
        Start(1, Row);
        T.Trap();
        Page.Run(Page::"NB1 Open Card", Row);
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure A2_List_OnOpen_RunRec_Trap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Open List";
    begin
        Start(2, Row);
        T.Trap();
        Page.Run(Page::"NB1 Open List", Row);
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure A3_Card_Action_RunRec_Trap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Card";
    begin
        Start(3, Row);
        T.Trap();
        Page.Run(Page::"NB1 Card", Row);
        Raise('unbound');
        T.Bind.Invoke();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure A4_List_Action_RunRec_Trap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 List";
    begin
        Start(4, Row);
        T.Trap();
        Page.Run(Page::"NB1 List", Row);
        Raise('unbound');
        T.Bind.Invoke();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure A5_List_VarBound_TrappedRun()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 List";
        P: Page "NB1 List";
    begin
        Start(5, Row);
        P.Hold();
        Raise('held');
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure B1_Card_VarRunHandled_ThenTrap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Card";
        P: Page "NB1 Card";
    begin
        Start(11, Row);
        P.Hold();
        Raise('held');
        P.Run();
        Raise('ran');
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Clear(P);
        Raise('gone');
        Report();
    end;

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure B2_Card_VarRunModalHandled_ThenTrap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Card";
        P: Page "NB1 Card";
    begin
        Start(12, Row);
        P.Hold();
        Raise('held');
        P.RunModal();
        Raise('ran');
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Clear(P);
        Raise('gone');
        Report();
    end;

    [Test]
    [HandlerFunctions('CardRaisingHandler')]
    procedure B3_Card_VarRunHandlerError_ThenTrap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Card";
        P: Page "NB1 Card";
    begin
        Start(13, Row);
        P.Hold();
        Raise('held');
        Commit();
        Fail := true;
        asserterror P.Run();
        Raise('ran');
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    [HandlerFunctions('WizardHandler')]
    procedure B4_Wizard_VarRunHandled_ThenTrap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Wizard";
        P: Page "NB1 Wizard";
    begin
        Start(14, Row);
        P.Hold();
        Raise('held');
        P.Run();
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure B5_Wizard_VarBound_TrappedRun()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Wizard";
        P: Page "NB1 Wizard";
    begin
        Start(15, Row);
        P.Hold();
        Raise('held');
        T.Trap();
        P.Run();
        Raise('open');
        T.Close();
        Raise('after');
        Clear(T);
        Raise('cleared');
        Report();
    end;

    [Test]
    procedure B6_Wizard_OnOpen_RunRec_Trap()
    var
        Row: Record "NB1 Row";
        T: TestPage "NB1 Open Wizard";
    begin
        Start(16, Row);
        T.Trap();
        Page.Run(Page::"NB1 Open Wizard", Row);
        Raise('open');
        T.Close();
        Raise('after');
        Report();
    end;

    [PageHandler]
    procedure CardHandler(var TP: TestPage "NB1 Card")
    begin
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var TP: TestPage "NB1 Card")
    begin
    end;

    [PageHandler]
    procedure CardRaisingHandler(var TP: TestPage "NB1 Card")
    begin
        if Fail then begin
            Fail := false;
            Error('handler failed');
        end;
    end;

    [PageHandler]
    procedure WizardHandler(var TP: TestPage "NB1 Wizard")
    begin
    end;
}

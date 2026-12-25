table 50400 "NB PLS Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { Caption = 'No.'; }
        field(2; Open; Boolean) { Caption = 'Open'; }
        field(3; Turner; Code[10])
        {
            Caption = 'Turner';

            trigger OnLookup()
            begin
                Rec.Open := not Rec.Open;
            end;
        }
        field(4; Related; Code[10]) { Caption = 'Related'; }
        field(5; Status; Option) { Caption = 'Status'; OptionMembers = Open,Released; OptionCaption = 'Open,Released'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50400 "NB PLS Heads"
{
    PageType = List;
    SourceTable = "NB PLE Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

page 50401 "NB PLS Lines"
{
    PageType = ListPart;
    SourceTable = "NB PLE Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Quantity; Rec.Quantity) { ApplicationArea = All; }
                field(Free; FreeValue) { ApplicationArea = All; Caption = 'Free'; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;

    trigger OnAfterGetRecord()
    begin
        FreeValue := Rec.Quantity;
    end;

    var
        FreeValue: Decimal;
}

page 50402 "NB PLS Card"
{
    PageType = Card;
    SourceTable = "NB PLS Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(DrillTurn; V1)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(DrillBoth; V2)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                        Flag := not Flag;
                    end;
                }
                field(DrillErr; V3)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(AssistTurn; V4)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(AssistErr; V5)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(LookTurn; V6)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        exit(false);
                    end;
                }
                field(LookErr; V7)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(LookPick; V8)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        Text := Text + 'A';
                        exit(true);
                    end;
                }
                field(LookSet; V9)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := Text + 'A';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(RelSet; Rec.Related)
                {
                    ApplicationArea = All;
                    TableRelation = "NB PLE Head";
                    LookupPageId = "NB PLS Heads";

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(TabTurn; Rec.Turner)
                {
                    ApplicationArea = All;
                }
                field(ValErr; V10)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
            }
            part(Plain; "NB PLS Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(EdFlag; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Flag;
                SubPageLink = Head = field("No.");
            }
            part(EdRec; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Rec.Open;
                SubPageLink = Head = field("No.");
            }
            part(EdStatus; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Rec.Status = Rec.Status::Open;
                SubPageLink = Head = field("No.");
            }
            part(EdShown; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Shown;
                SubPageLink = Head = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(TurnFlag)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                end;
            }
            action(TurnBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                    Flag := not Flag;
                end;
            }
            action(TurnErr)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                    Error('Stop');
                end;
            }
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Status := Rec.Status::Open;
                    Rec.Modify(false);
                    Shown := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Flag := Mode.GetFlag();
        Shown := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Mode.MoveTurns() then
            Flag := Mode.GetFlag() <> (Rec."No." in ['H2', '']);
        Shown := Rec.Status = Rec.Status::Open;
    end;

    var
        Mode: Codeunit "NB PLS Mode";
        Flag: Boolean;
        Shown: Boolean;
        V1, V2, V3, V4, V5, V6, V7, V8, V9, V10: Text[30];
}

page 50403 "NB PLS Document"
{
    PageType = Document;
    SourceTable = "NB PLS Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(DrillTurn; V1)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(DrillBoth; V2)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                        Flag := not Flag;
                    end;
                }
                field(DrillErr; V3)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(AssistTurn; V4)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(AssistErr; V5)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(LookTurn; V6)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        exit(false);
                    end;
                }
                field(LookErr; V7)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
                field(LookPick; V8)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Flag := not Flag;
                        Text := Text + 'A';
                        exit(true);
                    end;
                }
                field(LookSet; V9)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := Text + 'A';
                        exit(true);
                    end;

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(RelSet; Rec.Related)
                {
                    ApplicationArea = All;
                    TableRelation = "NB PLE Head";
                    LookupPageId = "NB PLS Heads";

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                    end;
                }
                field(TabTurn; Rec.Turner)
                {
                    ApplicationArea = All;
                }
                field(ValErr; V10)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Flag := not Flag;
                        Error('Stop');
                    end;
                }
            }
            part(Plain; "NB PLS Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field("No.");
            }
            part(EdFlag; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Flag;
                SubPageLink = Head = field("No.");
            }
            part(EdRec; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Rec.Open;
                SubPageLink = Head = field("No.");
            }
            part(EdStatus; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Rec.Status = Rec.Status::Open;
                SubPageLink = Head = field("No.");
            }
            part(EdShown; "NB PLS Lines")
            {
                ApplicationArea = All;
                Editable = Shown;
                SubPageLink = Head = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(TurnFlag)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                end;
            }
            action(TurnBoth)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                    Flag := not Flag;
                end;
            }
            action(TurnErr)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Flag := not Flag;
                    Error('Stop');
                end;
            }
            action(Reopen)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Status := Rec.Status::Open;
                    Rec.Modify(false);
                    Shown := true;
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Flag := Mode.GetFlag();
        Shown := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Mode.MoveTurns() then
            Flag := Mode.GetFlag() <> (Rec."No." in ['H2', '']);
        Shown := Rec.Status = Rec.Status::Open;
    end;

    var
        Mode: Codeunit "NB PLS Mode";
        Flag: Boolean;
        Shown: Boolean;
        V1, V2, V3, V4, V5, V6, V7, V8, V9, V10: Text[30];
}

codeunit 50400 "NB PLS Mode"
{
    SingleInstance = true;

    var
        FlagValue: Boolean;
        MoveValue: Boolean;
        Result: Text;

    procedure Start(NewFlag: Boolean; NewMove: Boolean)
    begin
        FlagValue := NewFlag;
        MoveValue := NewMove;
        Result := '';
    end;

    procedure GetFlag(): Boolean
    begin
        exit(FlagValue);
    end;

    procedure MoveTurns(): Boolean
    begin
        exit(MoveValue);
    end;

    procedure Put(Value: Text)
    begin
        Result += Value;
    end;

    procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    procedure Take(): Text
    begin
        exit(Result);
    end;
}

codeunit 50401 "NB PLS Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "NB PLS Mode";

    local procedure Initialize(Flag: Boolean; Move: Boolean; Rows: Integer)
    var
        Head: Record "NB PLS Head";
        Related: Record "NB PLE Head";
        Line: Record "NB PLE Line";
        I: Integer;
    begin
        Head.DeleteAll(false);
        Related.DeleteAll(false);
        Line.DeleteAll(false);
        for I := 1 to Rows do begin
            Head."No." := CopyStr(StrSubstNo('H%1', I), 1, 10);
            Head.Open := Flag <> (I = 2);
            Head.Status := Head.Status::Released;
            Head.Insert(false);
            Related."No." := Head."No.";
            Related.Insert(false);
            Line."No." := CopyStr(StrSubstNo('L%1', I), 1, 20);
            Line.Head := Head."No.";
            Line.Quantity := I;
            Line.Insert(false);
        end;
        Mode.Start(Flag, Move);
    end;

    local procedure SetStatusOpen()
    var
        Head: Record "NB PLS Head";
    begin
        Head.ModifyAll(Status, Head.Status::Open, false);
    end;

    local procedure Check(Want: Text)
    begin
        if Mode.Take() <> Want then
            Error('want <%1> got <%2>', Want, Mode.Take());
    end;

    local procedure ReadParts(var Host: TestPage "NB PLS Card")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Quantity.Editable()) + Mode.YN(Host.Plain.Quantity.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Quantity.Editable()) + Mode.YN(Host.EdFlag.Quantity.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdRec.Quantity.Editable()) + Mode.YN(Host.EdRec.Quantity.Enabled()) + Mode.YN(Host.EdRec.Free.Editable()));
    end;

    local procedure ReadFirst(var Host: TestPage "NB PLS Card")
    begin
        Mode.Put(' ' + Mode.YN(Host.EdStatus.Quantity.Editable()) + Mode.YN(Host.EdStatus.Quantity.Enabled()) + Mode.YN(Host.EdStatus.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdShown.Quantity.Editable()) + Mode.YN(Host.EdShown.Quantity.Enabled()) + Mode.YN(Host.EdShown.Free.Editable()));
    end;

    [ModalPageHandler]
    procedure PickHead(var Heads: TestPage "NB PLS Heads")
    begin
        Heads.Last();
        if Mode.Take() <> '' then
            Heads.First();
        Mode.Put('.');
        Heads.OK().Invoke();
    end;

    [Test]
    procedure Card_Read_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindNext_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H2');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Card_FindNextBack_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H2');
        Host.FindPreviousField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindFirst_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H2');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Card_FindFirstBack_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H2');
        Host.FindFirstField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindNextOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H3');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindFirstOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H3');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_GoToKeyOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.GoToKey('H3');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_LastOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.Last();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindMiss_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Mode.Put(Mode.YN(Host.FindNextField(Host.No, 'HX')));
        ReadParts(Host);
        Check('N NYN NYN NYN');
    end;

    [Test]
    procedure Card_Drill1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.DrillTurn.DrillDown();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_Drill2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.DrillTurn.DrillDown();
        Host.DrillTurn.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_DrillBoth_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.DrillBoth.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Assist1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.AssistTurn.AssistEdit();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_Assist2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.AssistTurn.AssistEdit();
        Host.AssistTurn.AssistEdit();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Look1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookTurn.Lookup();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_Look2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookTurn.Lookup();
        Host.LookTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Pick1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookPick.Lookup();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_Pick2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookPick.Lookup();
        Host.LookPick.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Set1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookSet.Lookup();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_Set2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookSet.Lookup();
        Host.LookSet.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    [HandlerFunctions('PickHead')]
    procedure Card_Rel1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.RelSet.Lookup();
        ReadParts(Host);
        Check('. NYN YYY NYN');
    end;

    [Test]
    [HandlerFunctions('PickHead')]
    procedure Card_Rel2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.RelSet.Lookup();
        Host.RelSet.Lookup();
        ReadParts(Host);
        Check('.. NYN NYN NYN');
    end;

    [Test]
    procedure Card_Tab1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.TabTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Card_Tab2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.TabTurn.Lookup();
        Host.TabTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Filter1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Card_Filter2_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.Filter.SetFilter("No.", 'H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_NewBack_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Host.New();
        Host.GoToKey('H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_ActBoth_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.TurnBoth.Invoke();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_DrillErr1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.DrillErr.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_DrillErr1_On()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.DrillErr.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Card_ActErr1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.TurnErr.Invoke();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Card_ActErr1_On()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.TurnErr.Invoke();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_ValErr1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.ValErr.SetValue('A');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_ValErr1_On()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.ValErr.SetValue('A');
        ReadParts(Host);
        Check(' NYN NYN NYY');
    end;

    [Test]
    procedure Card_LookErr1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.LookErr.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_LookErr1_On()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.LookErr.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Card_RecordOver_Off()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Row.Get('H3');
        Host.GoToRecord(Row);
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_RecordBack_Off()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Row.Get('H2');
        Host.GoToRecord(Row);
        Row.Get('H1');
        Host.GoToRecord(Row);
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_RecordMiss_Off()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Row."No." := 'HX';
        Mode.Put(Mode.YN(Host.GoToRecord(Row)));
        ReadParts(Host);
        Check('N NYN NYN NYN');
    end;

    [Test]
    procedure Card_GoToKeyMiss_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 2);
        Host.OpenEdit();
        Mode.Put(Mode.YN(Host.GoToKey('HX')));
        ReadParts(Host);
        Check('N NYN NYN NYN');
    end;

    [Test]
    procedure Card_FindPrevOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.Last();
        Host.FindPreviousField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_GoToKeyUpOver_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, true, 3);
        Host.OpenEdit();
        Host.Last();
        Host.GoToKey('H1');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_ValueBack_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookSet.Value := 'A';
        Host.LookSet.Value := 'B';
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Card_Value1_Off()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        Host.LookSet.Value := 'A';
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure PartFirst_Card_Read()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        ReadFirst(Host);
        Check(' NYN NYN');
    end;

    [Test]
    procedure PartFirst_Card_Reopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' YYY YYY');
    end;

    [Test]
    procedure PartFirst_Card_ReadReopen()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        ReadFirst(Host);
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' NYN NYN YYY YYY');
    end;

    [Test]
    procedure PartFirst_Card_OpenRow()
    var
        Host: TestPage "NB PLS Card";
    begin
        Initialize(false, false, 1);
        SetStatusOpen();
        Host.OpenEdit();
        ReadFirst(Host);
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' NYN NYN NYN NYN');
    end;

}

codeunit 50402 "NB PLS Document Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "NB PLS Mode";

    local procedure Initialize(Flag: Boolean; Move: Boolean; Rows: Integer)
    var
        Head: Record "NB PLS Head";
        Related: Record "NB PLE Head";
        Line: Record "NB PLE Line";
        I: Integer;
    begin
        Head.DeleteAll(false);
        Related.DeleteAll(false);
        Line.DeleteAll(false);
        for I := 1 to Rows do begin
            Head."No." := CopyStr(StrSubstNo('H%1', I), 1, 10);
            Head.Open := Flag <> (I = 2);
            Head.Status := Head.Status::Released;
            Head.Insert(false);
            Related."No." := Head."No.";
            Related.Insert(false);
            Line."No." := CopyStr(StrSubstNo('L%1', I), 1, 20);
            Line.Head := Head."No.";
            Line.Quantity := I;
            Line.Insert(false);
        end;
        Mode.Start(Flag, Move);
    end;

    local procedure SetStatusOpen()
    var
        Head: Record "NB PLS Head";
    begin
        Head.ModifyAll(Status, Head.Status::Open, false);
    end;

    local procedure Check(Want: Text)
    begin
        if Mode.Take() <> Want then
            Error('want <%1> got <%2>', Want, Mode.Take());
    end;

    local procedure ReadParts(var Host: TestPage "NB PLS Document")
    begin
        Mode.Put(' ' + Mode.YN(Host.Plain.Quantity.Editable()) + Mode.YN(Host.Plain.Quantity.Enabled()) + Mode.YN(Host.Plain.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdFlag.Quantity.Editable()) + Mode.YN(Host.EdFlag.Quantity.Enabled()) + Mode.YN(Host.EdFlag.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdRec.Quantity.Editable()) + Mode.YN(Host.EdRec.Quantity.Enabled()) + Mode.YN(Host.EdRec.Free.Editable()));
    end;

    local procedure ReadFirst(var Host: TestPage "NB PLS Document")
    begin
        Mode.Put(' ' + Mode.YN(Host.EdStatus.Quantity.Editable()) + Mode.YN(Host.EdStatus.Quantity.Enabled()) + Mode.YN(Host.EdStatus.Free.Editable()));
        Mode.Put(' ' + Mode.YN(Host.EdShown.Quantity.Editable()) + Mode.YN(Host.EdShown.Quantity.Enabled()) + Mode.YN(Host.EdShown.Free.Editable()));
    end;

    [ModalPageHandler]
    procedure PickHead(var Heads: TestPage "NB PLS Heads")
    begin
        Heads.Last();
        if Mode.Take() <> '' then
            Heads.First();
        Mode.Put('.');
        Heads.OK().Invoke();
    end;

    [Test]
    procedure Document_Read_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_FindNext_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H2');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_FindNextBack_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H2');
        Host.FindPreviousField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_FindFirst_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H2');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_FindFirstBack_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H2');
        Host.FindFirstField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_FindNextOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.FindNextField(Host.No, 'H3');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_FindFirstOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.FindFirstField(Host.No, 'H3');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_GoToKeyOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.GoToKey('H3');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_LastOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.Last();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_FindMiss_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Mode.Put(Mode.YN(Host.FindNextField(Host.No, 'HX')));
        ReadParts(Host);
        Check('N NYN YYY YYY');
    end;

    [Test]
    procedure Document_Drill1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.DrillTurn.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Drill2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.DrillTurn.DrillDown();
        Host.DrillTurn.DrillDown();
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_DrillBoth_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.DrillBoth.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Assist1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.AssistTurn.AssistEdit();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Assist2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.AssistTurn.AssistEdit();
        Host.AssistTurn.AssistEdit();
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_Look1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Look2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookTurn.Lookup();
        Host.LookTurn.Lookup();
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_Pick1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookPick.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Pick2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookPick.Lookup();
        Host.LookPick.Lookup();
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_Set1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookSet.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Set2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookSet.Lookup();
        Host.LookSet.Lookup();
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    [HandlerFunctions('PickHead')]
    procedure Document_Rel1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.RelSet.Lookup();
        ReadParts(Host);
        Check('. NYN NYN YYY');
    end;

    [Test]
    [HandlerFunctions('PickHead')]
    procedure Document_Rel2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.RelSet.Lookup();
        Host.RelSet.Lookup();
        ReadParts(Host);
        Check('.. NYN YYY YYY');
    end;

    [Test]
    procedure Document_Tab1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.TabTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_Tab2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.TabTurn.Lookup();
        Host.TabTurn.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_Filter1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_Filter2_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.Filter.SetFilter("No.", 'H1');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_NewBack_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Host.New();
        Host.GoToKey('H1');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_ActBoth_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.TurnBoth.Invoke();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_DrillErr1_Off()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.DrillErr.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_DrillErr1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.DrillErr.DrillDown();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_ActErr1_Off()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.TurnErr.Invoke();
        ReadParts(Host);
        Check(' NYN YYY NYN');
    end;

    [Test]
    procedure Document_ActErr1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.TurnErr.Invoke();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_ValErr1_Off()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.ValErr.SetValue('A');
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_ValErr1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.ValErr.SetValue('A');
        ReadParts(Host);
        Check(' NYN NYN NYY');
    end;

    [Test]
    procedure Document_LookErr1_Off()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 2);
        Host.OpenEdit();
        asserterror Host.LookErr.Lookup();
        ReadParts(Host);
        Check(' NYN NYN NYN');
    end;

    [Test]
    procedure Document_LookErr1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        asserterror Host.LookErr.Lookup();
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_RecordOver_On()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Row.Get('H3');
        Host.GoToRecord(Row);
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_RecordBack_On()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Row.Get('H2');
        Host.GoToRecord(Row);
        Row.Get('H1');
        Host.GoToRecord(Row);
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_RecordMiss_On()
    var
        Row: Record "NB PLS Head";
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Row."No." := 'HX';
        Mode.Put(Mode.YN(Host.GoToRecord(Row)));
        ReadParts(Host);
        Check('N NYN YYY YYY');
    end;

    [Test]
    procedure Document_GoToKeyMiss_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 2);
        Host.OpenEdit();
        Mode.Put(Mode.YN(Host.GoToKey('HX')));
        ReadParts(Host);
        Check('N NYN YYY YYY');
    end;

    [Test]
    procedure Document_FindPrevOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.Last();
        Host.FindPreviousField(Host.No, 'H1');
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_GoToKeyUpOver_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, true, 3);
        Host.OpenEdit();
        Host.Last();
        Host.GoToKey('H1');
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure Document_ValueBack_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookSet.Value := 'A';
        Host.LookSet.Value := 'B';
        ReadParts(Host);
        Check(' NYN YYY YYY');
    end;

    [Test]
    procedure Document_Value1_On()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(true, false, 2);
        Host.OpenEdit();
        Host.LookSet.Value := 'A';
        ReadParts(Host);
        Check(' NYN NYN YYY');
    end;

    [Test]
    procedure PartFirst_Document_Read()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        ReadFirst(Host);
        Check(' NYN NYN');
    end;

    [Test]
    procedure PartFirst_Document_Reopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' YYY YYY');
    end;

    [Test]
    procedure PartFirst_Document_ReadReopen()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 1);
        Host.OpenEdit();
        ReadFirst(Host);
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' NYN NYN YYY YYY');
    end;

    [Test]
    procedure PartFirst_Document_OpenRow()
    var
        Host: TestPage "NB PLS Document";
    begin
        Initialize(false, false, 1);
        SetStatusOpen();
        Host.OpenEdit();
        ReadFirst(Host);
        Host.Reopen.Invoke();
        ReadFirst(Host);
        Check(' NYN NYN NYN NYN');
    end;

}

controladdin "CPR AddIn"
{
    Scripts = 'script.js';
    event Ready();
}

table 50910 "CPR Buffer"
{
    TableType = Temporary;
    fields { field(1; "Line No."; Integer) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

page 50911 "CPR Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50912 "CPR Editable Card"
{
    ApplicationArea = All; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50913 "CPR NoActions Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Buffer"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

page 50914 "CPR Normal Card"
{
    ApplicationArea = All; Editable = false; Extensible = true; PageType = CardPart; SourceTable = "CPR Line"; UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            field(Status; StatusText) { ApplicationArea = All; Style = StrongAccent; StyleExpr = true; Visible = false; }
            usercontrol(Chart; "CPR AddIn") { ApplicationArea = All; trigger Ready() begin Log.AddPart('card.Ready'); end; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Refresh) { ApplicationArea = All; trigger OnAction() begin Log.AddPart('card.Refresh'); end; }
        }
    }
    var
        Log: Codeunit "CPR Log";
        StatusText: Text[250];
}

pageextension 50920 "CPR ListPlus Ext" extends "CPR ListPlus"
{
    layout
    {
        modify(ViewBy) { trigger OnAfterValidate() begin Log.Add('ext.after.ViewBy'); end; }
        addlast(Content)
        {
            part(Card; "CPR Card") { ApplicationArea = All; Visible = Flag; }
            part(EditableCard; "CPR Editable Card") { ApplicationArea = All; Visible = Flag; }
            part(NoActionsCard; "CPR NoActions Card") { ApplicationArea = All; Visible = Flag; }
            part(NormalCard; "CPR Normal Card") { ApplicationArea = All; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Flag := Way.ExtensionsWay(); end;
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way"; Flag: Boolean;
}

pageextension 50921 "CPR Lines Ext" extends "CPR Lines"
{
    layout
    {
        addafter(Capacity)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; AutoFormatType = 0; Visible = Flag; }
            field(ExtMoney; ExtQty) { ApplicationArea = All; AutoFormatType = 2; Visible = Flag; }
        }
    }
    trigger OnOpenPage() begin Log.AddPart('linesext.OnOpenPage'); Flag := Way.ExtensionsWay(); end;
    trigger OnAfterGetRecord() begin Log.AddPart('linesext.OnAfterGetRecord'); end;
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way"; Flag: Boolean; ExtQty: Decimal;
}

codeunit 50922 "CPR Way"
{
    SingleInstance = true;
    var Way: Boolean;
    procedure SetExtensionsWay(NewWay: Boolean) begin Way := NewWay; end;
    procedure ExtensionsWay(): Boolean begin exit(Way); end;
}

codeunit 50923 C
{
    var Log: Codeunit "CPR Log"; Way: Codeunit "CPR Way";

    local procedure Answer(Value: Boolean): Text
    begin
        if Value then exit('true;');
        exit('false;');
    end;

    local procedure Row()
    var R: Record "CPR Row";
    begin
        R."No." := 'ROW';
        if R.Insert() then;
    end;

    // The read's answer, the part triggers the read ran, the validate triggers of the SetValue, then the part triggers it ran.
    local procedure Finish(var P: TestPage "CPR ListPlus"; Read: Text): Text
    var AtRead: Text; Set: Text;
    begin
        AtRead := Log.TakePart();
        P.ViewBy.SetValue(Enum::"CPR Period"::Month);
        Set := Log.Take() + P.ViewBy.Value();
        exit(Read + '[' + AtRead + ']' + Set + '[' + Log.TakePart() + ']');
    end;

    local procedure Columns(Flag: Boolean): Text
    var P: TestPage "CPR ListPlus";
    begin
        Way.SetExtensionsWay(Flag); Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Lines.ExtQty.Visible()) + Answer(P.Lines.ExtMoney.Visible())));
    end;

    procedure ColumnsHidden(): Text begin exit(Columns(false)); end;
    procedure ColumnsShown(): Text begin exit(Columns(true)); end;

    local procedure Chart(Flag: Boolean): Text
    var P: TestPage "CPR ListPlus";
    begin
        Way.SetExtensionsWay(Flag); Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.Card.Visible())));
    end;

    procedure ChartHidden(): Text begin exit(Chart(false)); end;
    procedure ChartShown(): Text begin exit(Chart(true)); end;

    procedure EditableCardOpenEdit(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit(); Log.TakePart();
        exit(Finish(P, Answer(P.EditableCard.Editable())));
    end;

    procedure EditableCardOpenView(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenView(); Log.TakePart();
        exit(Finish(P, Answer(P.EditableCard.Editable())));
    end;

    procedure EmptyTable(): Text
    var P: TestPage "CPR ListPlus"; R: Record "CPR Row";
    begin
        R.DeleteAll(); P.OpenEdit();
        exit(Finish(P, Answer(P.Card.Visible())));
    end;

    procedure NoActionsEditable(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.NoActionsCard.Editable())));
    end;

    procedure NormalEditable(): Text
    var P: TestPage "CPR ListPlus";
    begin
        Row(); P.OpenEdit();
        exit(Finish(P, Answer(P.NormalCard.Editable())));
    end;
}

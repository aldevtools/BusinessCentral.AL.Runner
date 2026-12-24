
pageextension 50100 "NB CP ListPlus Ext" extends "XA ModVarCP ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
            end;
        }
        addlast(Content)
        {
            part(Served; "NB Served") { ApplicationArea = All; }
            part(TwoAddIns; "NB TwoAddIns") { ApplicationArea = All; }
            part(PageTrigger; "NB PageTrigger") { ApplicationArea = All; }
            part(ShownField; "NB ShownField") { ApplicationArea = All; }
            part(TwoFields; "NB TwoFields") { ApplicationArea = All; }
            part(RunAction; "NB RunAction") { ApplicationArea = All; }
            part(ListChart; "NB ListChart") { ApplicationArea = All; }
        }
    }
}

pageextension 50101 "NB CP Lines Ext" extends "XA ModVarCP Lines"
{
    layout
    {
        addafter(Allocated)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; AutoFormatType = 0; Caption = 'ExtQty'; DecimalPlaces = 0 : 5; }
            field(ExtMoney; ExtQty) { ApplicationArea = All; AutoFormatType = 2; Caption = 'ExtMoney'; DecimalPlaces = 0 : 5; }
        }
    }

    var
        ExtQty: Decimal;
}

pageextension 50102 "NB LP ListPlus Ext" extends "XA ModVarLP ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
            end;
        }
    }
}

pageextension 50103 "NB LP Lines Ext" extends "XA ModVarLP Lines"
{
    layout
    {
        addafter(Allocated)
        {
            field(ExtOther; ExtQty) { ApplicationArea = All; AutoFormatType = 1; Caption = 'ExtOther'; DecimalPlaces = 0 : 5; }
        }
    }

    var
        ExtQty: Decimal;
}

codeunit 50100 "NB Part Read Tests"
{
    Subtype = Test;

    [Test]
    procedure Part_Served()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Served.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_TwoAddIns()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.TwoAddIns.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_PageTrigger()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.PageTrigger.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_ShownField()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.ShownField.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_TwoFields()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.TwoFields.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_RunAction()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.RunAction.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_ListChart()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.ListChart.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Column_AutoFormatType0()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.ExtQty.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Column_AutoFormatType2()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.ExtMoney.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Column_AutoFormatType1()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarLP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.ExtOther.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    local procedure InsertRow(var Row: Record "XA ModVarPT Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'A';
        Row.Insert();
    end;
}

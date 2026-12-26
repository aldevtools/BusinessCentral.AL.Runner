
page 50130 "NB Own ListPlus"
{
    PageType = ListPlus;
    SourceTable = "XA ModVarPT Row";

    layout
    {
        area(Content)
        {
            field(ViewBy; ViewBy) { ApplicationArea = All; Caption = 'View by'; }
        }
    }

    var
        ViewBy: Enum "XA ModVarPT Period";
}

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
            part(Served; "NB Served") { ApplicationArea = All; Visible = Shown; }
            part(TwoAddIns; "NB TwoAddIns") { ApplicationArea = All; Visible = Shown; }
            part(PageTrigger; "NB PageTrigger") { ApplicationArea = All; Visible = Shown; }
            part(ShownField; "NB ShownField") { ApplicationArea = All; Visible = Shown; }
            part(TwoFields; "NB TwoFields") { ApplicationArea = All; Visible = Shown; }
            part(RecField; "NB RecField") { ApplicationArea = All; Visible = Shown; }
            part(FieldTrigger; "NB FieldTrigger") { ApplicationArea = All; Visible = Shown; }
            part(OtherStyle; "NB OtherStyle") { ApplicationArea = All; Visible = Shown; }
            part(StyleExprFalse; "NB StyleExprFalse") { ApplicationArea = All; Visible = Shown; }
            part(EditableTrue; "NB EditableTrue") { ApplicationArea = All; Visible = Shown; }
            part(Grouped; "NB Grouped") { ApplicationArea = All; Visible = Shown; }
            part(RunAction; "NB RunAction") { ApplicationArea = All; Visible = Shown; }
            part(NoOnAction; "NB NoOnAction") { ApplicationArea = All; Visible = Shown; }
            part(ToolTipAction; "NB ToolTipAction") { ApplicationArea = All; Visible = Shown; }
            part(ListChart; "NB ListChart") { ApplicationArea = All; Visible = Shown; }
            part(Extended; "NB Extended") { ApplicationArea = All; Visible = Shown; }
            part(NoField; "NB NoField") { ApplicationArea = All; Visible = Shown; }
            part(NoStyle; "NB NoStyle") { ApplicationArea = All; Visible = Shown; }
            part(CardProperty; "NB CardProperty") { ApplicationArea = All; Visible = Shown; }
            part(SystemPart; "NB SystemPart") { ApplicationArea = All; Visible = Shown; }
            part(NoActions; "NB NoActions") { ApplicationArea = All; Visible = Shown; }
            part(Normal; "NB Normal") { ApplicationArea = All; Visible = Shown; }
            part(Empty; "NB Empty") { ApplicationArea = All; Visible = Shown; }
            part(Linked; "NB Linked") { ApplicationArea = All; Visible = Shown; SubPageLink = "Code" = field("No."); }
            group(Box)
            {
            part(Grouped_Part; "NB Grouped_Part") { ApplicationArea = All; Visible = Shown; }
            }
            part(NoVisible; "NB Served") { ApplicationArea = All; }
            part(Captioned; "NB Served") { ApplicationArea = All; Visible = Shown; Caption = 'Cap'; }
        }
        addlast(FactBoxes)
        {
            part(FactBox; "NB FactBox") { ApplicationArea = All; Visible = Shown; }
        }
    }

    trigger OnOpenPage()
    begin
        Shown := true;
    end;

    var
        Shown: Boolean;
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

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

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

    trigger OnOpenPage()
    begin
        Shown := true;
    end;

    var
        Shown: Boolean;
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

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        ExtQty: Decimal;
}

pageextension 50104 "NB Bare ListPlus Ext" extends "XA ModVarLP Bare ListPlus"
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

    trigger OnOpenPage()
    begin
        Shown := true;
    end;

    var
        Shown: Boolean;
}

pageextension 50105 "NB Bare Lines Ext" extends "XA ModVarLP Bare Lines"
{
    layout
    {
        addafter(Allocated)
        {
            field(ExtRec; Rec.Load) { ApplicationArea = All; AutoFormatType = 2; Caption = 'ExtRec'; DecimalPlaces = 0 : 5; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        ExtQty: Decimal;
}

pageextension 50106 "NB Own ListPlus Ext" extends "NB Own ListPlus"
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
            part(Served; "NB Served") { ApplicationArea = All; Visible = Shown; }
        }
    }

    trigger OnOpenPage()
    begin
        Shown := true;
    end;

    var
        Shown: Boolean;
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
    procedure Part_RecField()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.RecField.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_FieldTrigger()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.FieldTrigger.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_OtherStyle()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.OtherStyle.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_StyleExprFalse()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.StyleExprFalse.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_EditableTrue()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.EditableTrue.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Grouped()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Grouped.Visible() then;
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
    procedure Part_NoOnAction()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoOnAction.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_ToolTipAction()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.ToolTipAction.Visible() then;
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
    procedure Part_Extended()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Extended.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoField()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoField.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoStyle()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoStyle.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_CardProperty()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.CardProperty.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_SystemPart()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.SystemPart.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Grouped_Part()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Grouped_Part.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Linked()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Linked.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_FactBox()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.FactBox.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoActions()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoActions.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Normal()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Normal.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Empty()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Empty.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoVisible()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoVisible.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Captioned()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Captioned.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Served_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Served.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_TwoFields_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.TwoFields.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Lines_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Lines_Column_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.Capacity.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_TwoAddIns_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.TwoAddIns.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoActions_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoActions.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Normal_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Normal.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_NoField_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.NoField.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Lines_VarColumn_Editable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.ExtMoney.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Lines_Editable_OpenView()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenView();
        if LP.Lines.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_TwoFields_OpenView()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenView();
        if LP.TwoFields.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Served_OpenView()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        InsertRow(Row);
        LP.OpenView();
        if LP.Served.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Served_EmptyTable()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarCP ListPlus";
    begin
        Row.DeleteAll();
        LP.OpenEdit();
        if LP.Served.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    procedure Part_Served_SameApp()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "NB Own ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Served.Visible() then;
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

    [Test]
    procedure Column_AutoFormatType2_RecField()
    var
        Row: Record "XA ModVarPT Row";
        LP: TestPage "XA ModVarLP Bare ListPlus";
    begin
        InsertRow(Row);
        LP.OpenEdit();
        if LP.Lines.ExtRec.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.Close();
    end;

    [Test]
    [HandlerFunctions('PageH')]
    procedure Route_PageRun()
    var
        Row: Record "XA ModVarPT Row";
    begin
        InsertRow(Row);
        Page.Run(Page::"XA ModVarCP ListPlus", Row);
    end;

    [Test]
    [HandlerFunctions('ModalH')]
    procedure Route_RunModalRec()
    var
        Row: Record "XA ModVarPT Row";
    begin
        InsertRow(Row);
        Page.RunModal(Page::"XA ModVarCP ListPlus", Row);
    end;

    [PageHandler]
    procedure PageH(var LP: TestPage "XA ModVarCP ListPlus")
    begin
        if LP.Served.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ModalH(var LP: TestPage "XA ModVarCP ListPlus")
    begin
        if LP.Served.Visible() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('EditableH')]
    procedure Route_RunModalRec_Editable()
    var
        Row: Record "XA ModVarPT Row";
    begin
        InsertRow(Row);
        Page.RunModal(Page::"XA ModVarCP ListPlus", Row);
    end;

    [ModalPageHandler]
    procedure EditableH(var LP: TestPage "XA ModVarCP ListPlus")
    begin
        if LP.Served.Editable() then;
        LP.ViewBy.SetValue(Enum::"XA ModVarPT Period"::Month);
        LP.OK().Invoke();
    end;

    local procedure InsertRow(var Row: Record "XA ModVarPT Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'A';
        Row.Insert();
    end;
}

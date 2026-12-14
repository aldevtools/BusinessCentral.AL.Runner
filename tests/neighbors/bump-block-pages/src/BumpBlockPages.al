// Neighbors of the page fixes of branch bump-block-pages: a CardPart cuegroup field's Visible read per row (BC 29,
// corpus:"PGC Keyword Member Tests"), the open of a ReportPreview page by OpenEdit (BC 27 and 28,
// corpus:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId), the Close error of an OpenNew temporary page whose OnOpenPage
// inserted the row (corpus:"PGON OpenNew Temp Test"), and the Close of a Card or List a ModalPageHandler left open after an
// error (corpus:"CEM Caught RunModal Tests").
table 50300 "BBP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Num; Integer) { }
        field(3; Flag; Boolean) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

page 50301 "BBP Part"
{
    PageType = CardPart;
    SourceTable = "BBP Row";

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Compare; Rec.Num) { ApplicationArea = All; Visible = Rec.Num > 0; }
                field(Negated; Rec.Num) { ApplicationArea = All; Visible = not (Rec.Num = 0); }
                field(FlagOnly; Rec.Num) { ApplicationArea = All; Visible = Rec.Flag; }
                field(Always; Rec.Num) { ApplicationArea = All; Visible = true; }
            }
            group(Plain)
            {
                field(InGroup; Rec.Num) { ApplicationArea = All; Visible = Rec.Num > 0; }
            }
        }
    }
}

page 50302 "BBP Card"
{
    PageType = Card;
    SourceTable = "BBP Row";

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Compare; Rec.Num) { ApplicationArea = All; Visible = Rec.Num > 0; }
            }
        }
    }
}

page 50303 "BBP Preview"
{
    PageType = ReportPreview;
    SourceTable = "BBP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Num; Rec.Num) { ApplicationArea = All; }
            }
        }
    }
}

page 50320 "BBP Preview Temp"
{
    PageType = ReportPreview;
    SourceTable = "BBP Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Num; Rec.Num) { ApplicationArea = All; }
            }
        }
    }
}

page 50321 "BBP Preview Two Fields"
{
    PageType = ReportPreview;
    SourceTable = "BBP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Num; Rec.Num) { ApplicationArea = All; }
                field(Num2; Rec.Num) { ApplicationArea = All; }
            }
        }
    }
}

page 50304 "BBP Preview Trigger"
{
    PageType = ReportPreview;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Text; Msg) { ApplicationArea = All; }
            }
        }
    }

    var
        Msg: Text;

    trigger OnOpenPage()
    begin
        Msg := 'opened';
    end;
}

table 50310 "BBP Guid Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Guid) { }
        field(2; Label; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

page 50305 "BBP Temp Card"
{
    PageType = Card;
    SourceTable = "BBP Guid Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

page 50311 "BBP Temp Int Card"
{
    PageType = Card;
    SourceTable = "BBP Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 5;
        Rec.Insert();
    end;
}

page 50306 "BBP Stored Card"
{
    PageType = Card;
    SourceTable = "BBP Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }
}

page 50307 "BBP Modal Card"
{
    PageType = Card;
    SourceTable = "BBP Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Ran.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Ran.Add('C');
    end;

    var
        Ran: Codeunit "BBP Log";
}

codeunit 50308 "BBP Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Add(Entry: Text)
    begin
        Text += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;
}

codeunit 50309 "BBP Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BBP Log";

    local procedure Row(var R: Record "BBP Row"; Num: Integer; Flag: Boolean)
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Num := Num;
        R.Flag := Flag;
        R.Insert();
    end;

    [Test]
    procedure CardPart_CuegroupCompare_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 1, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.Compare.Visible() then
            Error('Compare is hidden');
        P.Close();
    end;

    [Test]
    procedure CardPart_CuegroupCompare_FalseRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 0, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if P.Compare.Visible() then
            Error('Compare is shown');
        P.Close();
    end;

    [Test]
    procedure CardPart_CuegroupNegated_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 1, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.Negated.Visible() then
            Error('Negated is hidden');
        P.Close();
    end;

    [Test]
    procedure CardPart_CuegroupBoolean_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 1, true);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.FlagOnly.Visible() then
            Error('FlagOnly is hidden');
        P.Close();
    end;

    [Test]
    procedure CardPart_CuegroupConstant_Visible()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 0, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.Always.Visible() then
            Error('Always is hidden');
        P.Close();
    end;

    [Test]
    procedure CardPart_PlainGroupCompare_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 1, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.InGroup.Visible() then
            Error('InGroup is hidden');
        P.Close();
    end;

    [Test]
    procedure CardPart_CuegroupCompare_OpenView_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Part";
    begin
        Row(R, 1, false);
        P.OpenView();
        P.GoToRecord(R);
        if not P.Compare.Visible() then
            Error('Compare is hidden');
        P.Close();
    end;

    [Test]
    procedure Card_CuegroupCompare_TrueRow()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Card";
    begin
        Row(R, 1, false);
        P.OpenEdit();
        P.GoToRecord(R);
        if not P.Compare.Visible() then
            Error('Compare is hidden');
        P.Close();
    end;

    [Test]
    procedure ReportPreview_OpenEdit()
    var
        P: TestPage "BBP Preview";
    begin
        asserterror P.OpenEdit();
        if GetLastErrorText() <> 'The identifier ''ReportLayoutFormat'' could not be found.' then
            Error('OpenEdit: %1', GetLastErrorText());
    end;

    [Test]
    procedure ReportPreview_OpenEdit_PageWithTrigger()
    var
        P: TestPage "BBP Preview Trigger";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ReportPreview_OpenEdit_SourceTableTemporary()
    var
        P: TestPage "BBP Preview Temp";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ReportPreview_OpenEdit_TwoFields()
    var
        P: TestPage "BBP Preview Two Fields";
    begin
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ReportPreview_OpenView()
    var
        P: TestPage "BBP Preview";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure TempCard_OpenNew_SetValueClose_Code()
    var
        P: TestPage "BBP Temp Card";
    begin
        P.OpenNew();
        P.Label.SetValue('x');
        asserterror P.Close();
        if GetLastErrorCode() <> 'TestWrapped' then
            Error('code %1', GetLastErrorCode());
    end;

    // Main kept: a conflict on a non-blank key (the pins name the blank Guid key only) keeps its code.
    [Test]
    procedure TempIntCard_OpenNew_NonBlankKeyClose_CodeKept()
    var
        P: TestPage "BBP Temp Int Card";
    begin
        P.OpenNew();
        P.Id.SetValue(5);
        asserterror P.Close();
        if GetLastErrorCode() = 'TestWrapped' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure StoredCard_OpenNew_DuplicateClose_Code()
    var
        R: Record "BBP Row";
        P: TestPage "BBP Stored Card";
    begin
        Row(R, 1, false);
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Close();
        if GetLastErrorCode() <> 'DB:RecordExists' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('ModalCardRaises')]
    procedure ModalCard_NoTableTriggers_HandlerRaises_KeepsMain()
    begin
        Log.Take();
        asserterror Page.RunModal(Page::"BBP Modal Card");
        if GetLastErrorText() <> 'BBP handler error' then
            Error('error %1', GetLastErrorText());
        if Log.Take() <> 'QC' then
            Error('close triggers did not run');
    end;

    [ModalPageHandler]
    procedure ModalCardRaises(var P: TestPage "BBP Modal Card")
    begin
        Error('BBP handler error');
    end;
}

// Neighbor shapes for al-runner issue 9508: one fact of a measured cell changed at a time (DataCaptionKeptOpenTriggers.al,
// DataCaptionKeptOpenWide.al), and the CurrPage.Caption read on a page whose expression run at the open was skipped. Not a pin.

page 82820 "DKN Nav Save"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    AdditionalSearchTerms = 'find,search';
    SaveValues = true;
    Caption = 'DKN Nav Save';
    DataCaptionExpression = GetCaptionText();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo) { ApplicationArea = All; }
            }
            repeater(Lines)
            {
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "DKW Log";
        DocNo: Code[20];
        PageCaptionLbl: Label 'Entries - %1';

    procedure SetDoc(NewDocNo: Code[20])
    begin
        DocNo := NewDocNo;
    end;

    trigger OnInit()
    begin
        Log.Add('OnInit');
    end;

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('OnOpenPage');
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec.Insert();
        end;
    end;

    local procedure GetCaptionText(): Text
    begin
        if Rec."Table Name" <> '' then
            exit(StrSubstNo(PageCaptionLbl, Rec."Table Name"));
        exit('');
    end;
}

page 82821 "DKN Nav NoSave"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    AdditionalSearchTerms = 'find,search';
    Caption = 'DKN Nav NoSave';
    DataCaptionExpression = GetCaptionText();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo) { ApplicationArea = All; }
            }
            repeater(Lines)
            {
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "DKW Log";
        DocNo: Code[20];
        PageCaptionLbl: Label 'Entries - %1';

    procedure SetDoc(NewDocNo: Code[20])
    begin
        DocNo := NewDocNo;
    end;

    trigger OnInit()
    begin
        Log.Add('OnInit');
    end;

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('OnOpenPage');
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec.Insert();
        end;
    end;

    local procedure GetCaptionText(): Text
    begin
        if Rec."Table Name" <> '' then
            exit(StrSubstNo(PageCaptionLbl, Rec."Table Name"));
        exit('');
    end;
}

page 82822 "DKN Init Base"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    Caption = 'DKN Init Base';
    DataCaptionExpression = GetCaptionText();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo) { ApplicationArea = All; }
            }
            repeater(Lines)
            {
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "DKW Log";
        DocNo: Code[20];
        PageCaptionLbl: Label 'Entries - %1';

    procedure SetDoc(NewDocNo: Code[20])
    begin
        DocNo := NewDocNo;
    end;

    trigger OnInit()
    begin
        Log.Add('OnInit');
    end;

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('OnOpenPage');
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec.Insert();
        end;
    end;

    local procedure GetCaptionText(): Text
    begin
        if Rec."Table Name" <> '' then
            exit(StrSubstNo(PageCaptionLbl, Rec."Table Name"));
        exit('');
    end;
}

page 82823 "DKN Open Caption"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    Caption = 'DKN Open Caption';
    DataCaptionExpression = GetCaptionText();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(DocCtl; DocNo) { ApplicationArea = All; }
            }
            repeater(Lines)
            {
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadCap)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('cap=' + CurrPage.Caption);
                end;
            }
        }
    }

    var
        Log: Codeunit "DKW Log";
        DocNo: Code[20];
        PageCaptionLbl: Label 'Entries - %1';

    procedure SetDoc(NewDocNo: Code[20])
    begin
        DocNo := NewDocNo;
    end;

    trigger OnOpenPage()
    var
        i: Integer;
    begin
        Log.Add('OnOpenPage');
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec.Insert();
        end;
    end;

    local procedure GetCaptionText(): Text
    begin
        if Rec."Table Name" <> '' then
            exit(StrSubstNo(PageCaptionLbl, Rec."Table Name"));
        exit('');
    end;
}

codeunit 82825 "DKN Mgt Perm"
{
    Permissions = TableData "DKW Entry" = rimd;

    var
        CaptionText: Text;

    procedure SetCaption(NewCaption: Text)
    begin
        CaptionText := NewCaption;
    end;

    procedure GetCaption(): Text
    begin
        exit(CaptionText);
    end;
}

page 82824 "DKN L Perm"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    Caption = 'DKN L Perm';
    DataCaptionExpression = Mgt.GetCaption();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    var
        Mgt: Codeunit "DKN Mgt Perm";

    procedure SetSource(NewCaption: Text)
    begin
        Mgt.SetCaption(NewCaption);
    end;

    trigger OnInit()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnInit');
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnOpenPage');
    end;
}

codeunit 82831 "DKN Flip Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "DKW Log";
        Reads: Text;


    [Test]
    procedure NavSave_Rows3()
    var
        NavPage: Page "DKN Nav Save";
        P: TestPage "DKN Nav Save";
        Names: Text;
    begin
        Log.Wipe(3, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        if P.First() then
            repeat
                Names += P.TableCtl.Value + ';';
            until not P.Next();
        Reads := 'doc=' + P.DocCtl.Value + ' rows=' + Names + ' log=' + Log.Joined();
        P.Close();
    end;

    [Test]
    procedure NavSave_Rows11()
    var
        NavPage: Page "DKN Nav Save";
        P: TestPage "DKN Nav Save";
        Names: Text;
    begin
        Log.Wipe(11, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        if P.First() then
            repeat
                Names += P.TableCtl.Value + ';';
            until not P.Next();
        Reads := 'doc=' + P.DocCtl.Value + ' rows=' + Names + ' log=' + Log.Joined();
        P.Close();
    end;

    [Test]
    procedure NavNoSave_Rows3()
    var
        NavPage: Page "DKN Nav NoSave";
        P: TestPage "DKN Nav NoSave";
        Names: Text;
    begin
        Log.Wipe(3, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        if P.First() then
            repeat
                Names += P.TableCtl.Value + ';';
            until not P.Next();
        Reads := 'doc=' + P.DocCtl.Value + ' rows=' + Names + ' log=' + Log.Joined();
        P.Close();
    end;

    [Test]
    procedure InitBase_Rows1()
    var
        NavPage: Page "DKN Init Base";
        P: TestPage "DKN Init Base";
        Names: Text;
    begin
        Log.Wipe(1, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        if P.First() then
            repeat
                Names += P.TableCtl.Value + ';';
            until not P.Next();
        Reads := 'doc=' + P.DocCtl.Value + ' rows=' + Names + ' log=' + Log.Joined();
        P.Close();
    end;

    [Test]
    procedure InitBase_Rows2()
    var
        NavPage: Page "DKN Init Base";
        P: TestPage "DKN Init Base";
        Names: Text;
    begin
        Log.Wipe(2, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        if P.First() then
            repeat
                Names += P.TableCtl.Value + ';';
            until not P.Next();
        Reads := 'doc=' + P.DocCtl.Value + ' rows=' + Names + ' log=' + Log.Joined();
        P.Close();
    end;

    [Test]
    procedure OpenCaption_CurrPageCaptionRead()
    var
        NavPage: Page "DKN Open Caption";
        P: TestPage "DKN Open Caption";
    begin
        Log.Wipe(1, true);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        P.ReadCap.Invoke();
        if Log.Joined() <> 'OnOpenPage | cap=DKN Open Caption' then
            Error('log: %1', Log.Joined());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('HPerm')]
    procedure LPerm_Modal_EntryNoOne()
    var
        LinesPage: Page "DKN L Perm";
        View: Record "DKW Entry" temporary;
    begin
        Log.Wipe(0, true);
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
    end;

    [ModalPageHandler]
    procedure HPerm(var P: TestPage "DKN L Perm")
    begin
        Reads := Format(P.First());
    end;

    [Test]
    [HandlerFunctions('HProm')]
    procedure Prom_Direct_ThreeNonKey()
    var
        PromPage: Page "DKW Prom Pure";
        View: Record "DKW Entry" temporary;
    begin
        Log.Wipe(0, true);
        Reads := '';
        View.SetRange("Src Type", View."Src Type"::Sales);
        View.SetRange("Src ID", 'SO1');
        View.SetRange("Src Line", 10000);
        PromPage.SetSource(View."Src Type"::Sales);
        PromPage.SetTableView(View);
        PromPage.RunModal();
    end;

    [Test]
    [HandlerFunctions('HProm')]
    procedure Prom_Direct_FourFilters()
    var
        PromPage: Page "DKW Prom Pure";
        View: Record "DKW Entry" temporary;
    begin
        Log.Wipe(0, true);
        Reads := '';
        View.SetRange("Src Type", View."Src Type"::Sales);
        View.SetRange("Src ID", 'SO1');
        View.SetRange("Src Line", 10000);
        View.SetRange(Qty, 9);
        PromPage.SetSource(View."Src Type"::Sales);
        PromPage.SetTableView(View);
        PromPage.RunModal();
    end;

    [Test]
    [HandlerFunctions('HProm')]
    procedure Prom_Direct_KeyFilter()
    var
        PromPage: Page "DKW Prom Pure";
        View: Record "DKW Entry" temporary;
    begin
        Log.Wipe(0, true);
        Reads := '';
        View.SetRange("Src Type", View."Src Type"::Sales);
        View.SetRange("Src ID", 'SO1');
        View.SetRange("Entry No.", 1);
        PromPage.SetSource(View."Src Type"::Sales);
        PromPage.SetTableView(View);
        PromPage.RunModal();
    end;

    [Test]
    [HandlerFunctions('HProm')]
    procedure Prom_Direct_ResultUsed()
    var
        PromPage: Page "DKW Prom Pure";
        View: Record "DKW Entry" temporary;
        Result: Action;
    begin
        Log.Wipe(0, true);
        Reads := '';
        View.SetRange("Src Type", View."Src Type"::Sales);
        View.SetRange("Src ID", 'SO1');
        View.SetRange("Src Line", 10000);
        PromPage.SetSource(View."Src Type"::Sales);
        PromPage.SetTableView(View);
        Result := PromPage.RunModal();
    end;

    [ModalPageHandler]
    procedure HProm(var P: TestPage "DKW Prom Pure")
    begin
        if P.First() then
            repeat
                Reads += P.DateCtl.Value + '/' + P.QtyCtl.Value + ';';
            until not P.Next();
        P.Accept.Invoke();
    end;
}

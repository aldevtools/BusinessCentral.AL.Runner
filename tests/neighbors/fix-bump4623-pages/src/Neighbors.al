// Neighbors of the OpenNew rule for pages whose OnOpenPage inserted rows (runner issue 10306; probe
// OpenNewTempOnOpenPageRow.al at corpus 4623dffc). The copies of the probe's pages run the rule on the head; every
// other page differs from the probe in one fact the rule reads and keeps main's result.

table 74860 "N Setting"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Guid) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 74861 "N Numbered"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; No; Integer) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; No) { Clustered = true; } }
}

table 74859 "N Wide"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Label; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Extra; Integer) { DataClassification = SystemMetadata; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 74862 "N Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

codeunit 74858 "N Log Other"
{
    procedure Add(Entry: Text)
    var
        L: Codeunit "N Log";
    begin
        L.Add('other:' + Entry);
    end;
}

codeunit 74857 "N Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"N Nav Temp Two Subscribed", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

// copy of probe page 64863
page 74863 "N Nav Temp"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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

// copy of probe page 64864
page 74864 "N Nav Temp Logged"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Label);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec.Label);
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec.Label);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// copy of probe page 64865
page 74865 "N Card Temp"
{
    PageType = Card;
    SourceTable = "N Setting";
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

// copy of probe page 64866
page 74866 "N Nav Db"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";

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

// copy of probe page 64867
page 74867 "N Nav Temp Two"
{
    PageType = NavigatePage;
    SourceTable = "N Numbered";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { ApplicationArea = All; }
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Label := 'first';
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Label := 'second';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Format(Rec.No) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// copy of probe page 64868
page 74868 "N Card Temp Logged"
{
    PageType = Card;
    SourceTable = "N Setting";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Label);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec.Label);
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec.Label);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// OnOpenPage body not the probe's
page 74870 "N Nav Temp Label Set"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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
        Rec.Label := 'x';
        Rec.Insert();
    end;
}

// OnNewRecord body not the probe's
page 74871 "N Nav Temp Logged Other New"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('Z');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Label);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec.Label);
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec.Label);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// three rows
page 74872 "N Nav Temp Three"
{
    PageType = NavigatePage;
    SourceTable = "N Numbered";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { ApplicationArea = All; }
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Label := 'first';
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Label := 'second';
        Rec.Insert();
        Rec.Init();
        Rec.No := 3;
        Rec.Label := 'third';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Format(Rec.No) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// two rows inserted in descending key order: Rec on the first row of the view, not the last
page 74873 "N Nav Temp Two Desc"
{
    PageType = NavigatePage;
    SourceTable = "N Numbered";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { ApplicationArea = All; }
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 2;
        Rec.Label := 'second';
        Rec.Insert();
        Rec.Init();
        Rec.No := 1;
        Rec.Label := 'first';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Format(Rec.No) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// OnOpenPage holds a SetRange after the insert
page 74874 "N Nav Temp Open SetRange"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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
        Rec.SetRange(Label, '');
    end;
}

// a Card over the database table
page 74875 "N Card Db"
{
    PageType = Card;
    SourceTable = "N Setting";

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

// page 64867 with a subscriber
page 74876 "N Nav Temp Two Subscribed"
{
    PageType = NavigatePage;
    SourceTable = "N Numbered";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { ApplicationArea = All; }
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Label := 'first';
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Label := 'second';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Format(Rec.No) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
}

// page 64867, the log's Add not the probe's
page 74877 "N Nav Temp Two Other Log"
{
    PageType = NavigatePage;
    SourceTable = "N Numbered";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { ApplicationArea = All; }
            field(Label; Rec.Label) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Label := 'first';
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Label := 'second';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Format(Rec.No) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log Other";
}

// page 64863 over a table with a third field (main's wizard shape)
page 74878 "N Nav Temp Wide"
{
    PageType = NavigatePage;
    SourceTable = "N Wide";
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

// two rows over a table that is not the probe's
page 74879 "N Nav Temp Two Wide"
{
    PageType = NavigatePage;
    SourceTable = "N Wide";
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
        Rec.Id := 1;
        Rec.Label := 'first';
        Rec.Insert();
        Rec.Init();
        Rec.Id := 2;
        Rec.Label := 'second';
        Rec.Insert();
    end;
}

// The measured kind, not a copy of a probe page: other table, names, OnOpenPage constant and log texts
table 74856 "N Kind Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Code; Code[10]) { DataClassification = CustomerContent; }
        field(2; Name; Text[50]) { DataClassification = CustomerContent; }
    }

    keys { key(PK; Code) { Clustered = true; } }
}

// one condition missed: the table has an OnModify trigger
table 74855 "N Kind Row Trigger"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Code; Code[10]) { DataClassification = CustomerContent; }
        field(2; Name; Text[50]) { DataClassification = CustomerContent; }
    }

    keys { key(PK; Code) { Clustered = true; } }

    trigger OnModify()
    begin
    end;
}

page 74880 "N Kind"
{
    PageType = NavigatePage;
    SourceTable = "N Kind Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('new');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('cur ' + Rec.Code);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('mod ' + Rec.Name);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('close ' + Format(Rec.Count()));
    end;

    var
        Log: Codeunit "N Log";
}

// one condition missed: OnClosePage writes a field of Rec
page 74881 "N Kind Close Writes"
{
    PageType = NavigatePage;
    SourceTable = "N Kind Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Rec.Name := 'closed';
        Log.Add('close ' + Rec.Name);
    end;

    var
        Log: Codeunit "N Log";
}

// one condition missed: the source table has an OnModify trigger
page 74882 "N Kind Table Trigger"
{
    PageType = NavigatePage;
    SourceTable = "N Kind Row Trigger";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Code := 'A';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
        Log.Add('close ' + Format(Rec.Count()));
    end;

    var
        Log: Codeunit "N Log";
}

codeunit 74854 "N Log Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnLogged(Entry: Text)
    begin
    end;
}

codeunit 74853 "N Log Publisher Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"N Log Publisher", 'OnLogged', '', false, false)]
    local procedure LogIt(Entry: Text)
    var
        L: Codeunit "N Log";
    begin
        L.Add('sub:' + Entry);
    end;
}

// copy of probe page 64864 whose OnAfterGetCurrRecord also calls a page procedure that assigns Rec
page 74883 "N Nav Temp Call Sets Rec"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Label);
        SetIt();
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec.Label);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Rec.Label);
    end;

    procedure SetIt()
    begin
        Rec := Other;
    end;

    var
        Log: Codeunit "N Log";
        Other: Record "N Setting";
}

// copy of probe page 64864 whose OnAfterGetCurrRecord also calls an event publisher
page 74884 "N Nav Temp Calls Publisher"
{
    PageType = NavigatePage;
    SourceTable = "N Setting";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Label);
        Pub.OnLogged('C:' + Rec.Label);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec.Label);
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X:' + Format(Rec.Count()) + ':' + Rec.Label);
    end;

    var
        Log: Codeunit "N Log";
        Pub: Codeunit "N Log Publisher";
}

codeunit 74869 "N OpenNew Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N Log";

    local procedure Initialize()
    var
        Setting: Record "N Setting";
    begin
        Setting.DeleteAll();
        Log.Take();
    end;

    local procedure Rows(): Text
    var
        Setting: Record "N Setting";
    begin
        exit(Format(Setting.Count()));
    end;

    [TryFunction]
    local procedure TrySetNavTemp(var P: TestPage "N Nav Temp")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTemp(var P: TestPage "N Nav Temp")
    begin
        P.Close();
    end;

    // copy of probe page 64863
    [Test]
    procedure NavTemp_OpenNew()
    var
        P: TestPage "N Nav Temp";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTemp(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTemp(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempLogged(var P: TestPage "N Nav Temp Logged")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempLogged(var P: TestPage "N Nav Temp Logged")
    begin
        P.Close();
    end;

    // copy of probe page 64864
    [Test]
    procedure NavTempLogged_OpenNew()
    var
        P: TestPage "N Nav Temp Logged";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempLogged(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempLogged(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardTemp(var P: TestPage "N Card Temp")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardTemp(var P: TestPage "N Card Temp")
    begin
        P.Close();
    end;

    // copy of probe page 64865
    [Test]
    procedure CardTemp_OpenNew()
    var
        P: TestPage "N Card Temp";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetCardTemp(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseCardTemp(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavDb(var P: TestPage "N Nav Db")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavDb(var P: TestPage "N Nav Db")
    begin
        P.Close();
    end;

    // copy of probe page 64866
    [Test]
    procedure NavDb_OpenNew()
    var
        P: TestPage "N Nav Db";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavDb(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavDb(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTwo(var P: TestPage "N Nav Temp Two")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTwo(var P: TestPage "N Nav Temp Two")
    begin
        P.Close();
    end;

    // copy of probe page 64867
    [Test]
    procedure NavTempTwo_OpenNew()
    var
        P: TestPage "N Nav Temp Two";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempTwo(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempTwo(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardTempLogged(var P: TestPage "N Card Temp Logged")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardTempLogged(var P: TestPage "N Card Temp Logged")
    begin
        P.Close();
    end;

    // copy of probe page 64868
    [Test]
    procedure CardTempLogged_OpenNew()
    var
        P: TestPage "N Card Temp Logged";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetCardTempLogged(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseCardTempLogged(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempLabelSet(var P: TestPage "N Nav Temp Label Set")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempLabelSet(var P: TestPage "N Nav Temp Label Set")
    begin
        P.Close();
    end;

    // OnOpenPage body not the probe's
    [Test]
    procedure NavTempLabelSet_OpenNew()
    var
        P: TestPage "N Nav Temp Label Set";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempLabelSet(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempLabelSet(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempLoggedOtherNew(var P: TestPage "N Nav Temp Logged Other New")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempLoggedOtherNew(var P: TestPage "N Nav Temp Logged Other New")
    begin
        P.Close();
    end;

    // OnNewRecord body not the probe's
    [Test]
    procedure NavTempLoggedOtherNew_OpenNew()
    var
        P: TestPage "N Nav Temp Logged Other New";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempLoggedOtherNew(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempLoggedOtherNew(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempThree(var P: TestPage "N Nav Temp Three")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempThree(var P: TestPage "N Nav Temp Three")
    begin
        P.Close();
    end;

    // three rows
    [Test]
    procedure NavTempThree_OpenNew()
    var
        P: TestPage "N Nav Temp Three";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempThree(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempThree(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTwoDesc(var P: TestPage "N Nav Temp Two Desc")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTwoDesc(var P: TestPage "N Nav Temp Two Desc")
    begin
        P.Close();
    end;

    // two rows inserted in descending key order: Rec on the first row of the view, not the last
    [Test]
    procedure NavTempTwoDesc_OpenNew()
    var
        P: TestPage "N Nav Temp Two Desc";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempTwoDesc(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempTwoDesc(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempOpenSetRange(var P: TestPage "N Nav Temp Open SetRange")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempOpenSetRange(var P: TestPage "N Nav Temp Open SetRange")
    begin
        P.Close();
    end;

    // OnOpenPage holds a SetRange after the insert
    [Test]
    procedure NavTempOpenSetRange_OpenNew()
    var
        P: TestPage "N Nav Temp Open SetRange";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempOpenSetRange(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempOpenSetRange(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetCardDb(var P: TestPage "N Card Db")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseCardDb(var P: TestPage "N Card Db")
    begin
        P.Close();
    end;

    // a Card over the database table
    [Test]
    procedure CardDb_OpenNew()
    var
        P: TestPage "N Card Db";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetCardDb(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseCardDb(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTwoSubscribed(var P: TestPage "N Nav Temp Two Subscribed")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTwoSubscribed(var P: TestPage "N Nav Temp Two Subscribed")
    begin
        P.Close();
    end;

    // page 64867 with a subscriber
    [Test]
    procedure NavTempTwoSubscribed_OpenNew()
    var
        P: TestPage "N Nav Temp Two Subscribed";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempTwoSubscribed(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempTwoSubscribed(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTwoOtherLog(var P: TestPage "N Nav Temp Two Other Log")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTwoOtherLog(var P: TestPage "N Nav Temp Two Other Log")
    begin
        P.Close();
    end;

    // page 64867, the log's Add not the probe's
    [Test]
    procedure NavTempTwoOtherLog_OpenNew()
    var
        P: TestPage "N Nav Temp Two Other Log";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempTwoOtherLog(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempTwoOtherLog(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempWide(var P: TestPage "N Nav Temp Wide")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempWide(var P: TestPage "N Nav Temp Wide")
    begin
        P.Close();
    end;

    // page 64863 over a table with a third field (main's wizard shape)
    [Test]
    procedure NavTempWide_OpenNew()
    var
        P: TestPage "N Nav Temp Wide";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempWide(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempWide(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempTwoWide(var P: TestPage "N Nav Temp Two Wide")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempTwoWide(var P: TestPage "N Nav Temp Two Wide")
    begin
        P.Close();
    end;

    // two rows over a table that is not the probe's
    [Test]
    procedure NavTempTwoWide_OpenNew()
    var
        P: TestPage "N Nav Temp Two Wide";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempTwoWide(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempTwoWide(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    // page 64866 over a database table that already holds a row: Rec stands on the first of two rows
    [Test]
    procedure NavDb_StoredRowBefore_OpenNew()
    var
        Setting: Record "N Setting";
        P: TestPage "N Nav Db";
        R: Text;
    begin
        Initialize();
        Setting.Id := CreateGuid();
        Setting.Label := 'stored';
        Setting.Insert();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavDb(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavDb(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetKind(var P: TestPage "N Kind")
    begin
        P.Name.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseKind(var P: TestPage "N Kind")
    begin
        P.Close();
    end;

    [Test]
    procedure Kind_OpenNew()
    var
        P: TestPage "N Kind";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Name.Value();
        if TrySetKind(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Name.Value();
        if TryCloseKind(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2', R, Log.Take());
    end;

    [TryFunction]
    local procedure TrySetKindCloseWrites(var P: TestPage "N Kind Close Writes")
    begin
        P.Name.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseKindCloseWrites(var P: TestPage "N Kind Close Writes")
    begin
        P.Close();
    end;

    [Test]
    procedure KindCloseWrites_OpenNew()
    var
        P: TestPage "N Kind Close Writes";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Name.Value();
        if TrySetKindCloseWrites(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Name.Value();
        if TryCloseKindCloseWrites(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2', R, Log.Take());
    end;

    [TryFunction]
    local procedure TrySetKindTableTrigger(var P: TestPage "N Kind Table Trigger")
    begin
        P.Name.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseKindTableTrigger(var P: TestPage "N Kind Table Trigger")
    begin
        P.Close();
    end;

    [Test]
    procedure KindTableTrigger_OpenNew()
    var
        P: TestPage "N Kind Table Trigger";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Name.Value();
        if TrySetKindTableTrigger(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Name.Value();
        if TryCloseKindTableTrigger(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2', R, Log.Take());
    end;

    [TryFunction]
    local procedure TrySetNavTempCallSetsRec(var P: TestPage "N Nav Temp Call Sets Rec")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempCallSetsRec(var P: TestPage "N Nav Temp Call Sets Rec")
    begin
        P.Close();
    end;

    // a trigger calls a page procedure that assigns Rec
    [Test]
    procedure NavTempCallSetsRec_OpenNew()
    var
        P: TestPage "N Nav Temp Call Sets Rec";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempCallSetsRec(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempCallSetsRec(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;

    [TryFunction]
    local procedure TrySetNavTempCallsPublisher(var P: TestPage "N Nav Temp Calls Publisher")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure TryCloseNavTempCallsPublisher(var P: TestPage "N Nav Temp Calls Publisher")
    begin
        P.Close();
    end;

    // a trigger calls an event publisher, whose subscriber logs
    [Test]
    procedure NavTempCallsPublisher_OpenNew()
    var
        P: TestPage "N Nav Temp Calls Publisher";
        R: Text;
    begin
        Initialize();
        P.OpenNew();
        R := 'open=' + P.Label.Value();
        if TrySetNavTempCallsPublisher(P) then R += ' set=ok' else R += ' set=' + GetLastErrorText();
        R += ' shown=' + P.Label.Value();
        if TryCloseNavTempCallsPublisher(P) then R += ' close=ok' else R += ' close=' + GetLastErrorCode() + ':' + GetLastErrorText();
        Error('%1 log=%2 rows=%3', R, Log.Take(), Rows());
    end;
}

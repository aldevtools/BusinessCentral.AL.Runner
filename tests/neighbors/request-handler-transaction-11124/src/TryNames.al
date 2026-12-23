// The name in the TryFunctionWrite text is the caller of the procedure that uses the result of the TryFunction (corpus PR 2523,
// ReportHandlerTryNames.al), and writes of further handlers a request page handler reaches.
table 50820 "RN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Text[30])
        {
            trigger OnValidate()
            begin
                LevelOne();
            end;
        }
    }
    keys { key(PK; Id) { } }

    trigger OnModify()
    begin
        LevelOne();
    end;

    local procedure LevelOne()
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;
}
codeunit 50821 "RN Writer"
{
    trigger OnRun()
    begin
        LevelTwo();
    end;

    procedure LevelOne()
    begin
        LevelTwo();
    end;

    local procedure LevelTwo()
    begin
        if TryWrite() then;
    end;

    [TryFunction]
    procedure TryWrite()
    var
        Row: Record "RN Row";
    begin
        Row.Id := 2;
        Row.Insert();
    end;

    procedure RaisePlain()
    begin
        OnPlain();
    end;

    procedure RaiseIsolated()
    begin
        OnIsolated();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPlain()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated()
    begin
    end;
}
codeunit 50827 "RN Guarded"
{
    trigger OnRun()
    var
        Writer: Codeunit "RN Writer";
    begin
        Writer.LevelOne();
    end;
}
codeunit 50822 "RN Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RN Writer", 'OnPlain', '', false, false)]
    local procedure OnPlain()
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RN Writer", 'OnIsolated', '', false, false)]
    local procedure OnIsolated()
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;
}
// The database events of this table: BC runs their subscribers from a scope of its own.
table 50828 "RN Source"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}
page 50829 "RN Card"
{
    SourceTable = "RN Source";
    layout { area(Content) { field(Tag; Rec.Tag) { } } }
}
codeunit 50829 "RN Table Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if not (Place.Get() in ['AfterModify', 'AfterDelete', 'AfterRename', 'BeforeModify', 'BeforeDelete', 'BeforeRename', 'BeforeValidate', 'PageBefore', 'PageAfter']) then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'BeforeModify' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'BeforeDelete' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'BeforeRename' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnBeforeValidateEvent', 'Tag', false, false)]
    local procedure BeforeValidate(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'BeforeValidate' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Page, Page::"RN Card", 'OnBeforeValidateEvent', 'Tag', false, false)]
    local procedure PageBefore(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'PageBefore' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Page, Page::"RN Card", 'OnAfterValidateEvent', 'Tag', false, false)]
    local procedure PageAfter(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'PageAfter' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'AfterModify' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'AfterDelete' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnAfterRenameEvent', '', false, false)]
    local procedure AfterRename(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if Place.Get() = 'AfterRename' then
            if Writer.TryWrite() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RN Source", 'OnAfterValidateEvent', 'Tag', false, false)]
    local procedure AfterValidate(var Rec: Record "RN Source")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
    begin
        if not (Place.Get() in ['BeforeValidate', 'PageBefore', 'PageAfter']) then
            if Writer.TryWrite() then;
    end;
}
codeunit 50823 "RN Place"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Set(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}
report 50824 "RN Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Loop; "RN Row") { DataItemTableView = where(Id = const(1)); } }
    requestpage { layout { area(Content) { } } }
}
report 50825 "RN Second"
{
    ProcessingOnly = true;
    dataset { dataitem(Loop; "RN Row") { DataItemTableView = where(Id = const(1)); } }
    requestpage { layout { area(Content) { } } }
}
codeunit 50826 "RN Tests"
{
    Subtype = Test;

    // First, so that no refused test of main leaves its row behind. Nothing reads the text or the code: a pass as on main, without a flag.
    [Test]
    procedure Unread_TwoDeep()
    var
        Row: Record "RN Row";
    begin
        Start('');
        asserterror LevelOne(false);
        if Row.Get(2) then
            Error('the row is there');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Handler_TwoDeep()
    begin
        RunReport('two', 'LevelOne');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Handler_ThreeDeep()
    begin
        RunReport('three', 'LevelTwo');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Handler_OtherCodeunit()
    begin
        RunReport('other', 'LevelOne');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Handler_Subscriber()
    begin
        RunReport('plain', 'OnPlain');
    end;

    // The event swallows the error.
    [Test]
    [HandlerFunctions('PageOk')]
    procedure Handler_IsolatedSubscriber()
    begin
        Start('isolated');
        Report.Run(Report::"RN Report");
        CheckName('OnIsolated');
    end;

    [Test]
    [HandlerFunctions('PageOk,MessageUsesTry')]
    procedure Handler_MessageHandler()
    begin
        RunReport('message', 'PageOk');
    end;

    [Test]
    procedure Test_TwoDeep()
    begin
        Start('');
        asserterror LevelOne(false);
        CheckName('LevelOne');
    end;

    [Test]
    procedure Test_CodeunitRun()
    begin
        Start('');
        asserterror Codeunit.Run(Codeunit::"RN Writer");
        CheckName('OnRun');
    end;

    [Test]
    procedure Test_FieldTrigger()
    var
        Row: Record "RN Row";
    begin
        Start('');
        asserterror Row.Validate(Tag, 'x');
        CheckName('Tag - OnValidate');
    end;

    [Test]
    procedure Database_InsertByTestMethod()
    var
        Source: Record "RN Source";
    begin
        Start('');
        asserterror Source.Insert();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_InsertByHelper()
    begin
        Start('');
        asserterror InsertSource();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_Modify()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('AfterModify');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Modify();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_Delete()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('AfterDelete');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Delete();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_Rename()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('AfterRename');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Rename(2);
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_BeforeModify()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('BeforeModify');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Modify();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_BeforeDelete()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('BeforeDelete');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Delete();
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_BeforeRename()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('BeforeRename');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Rename(2);
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    procedure Database_BeforeValidate()
    var
        Source: Record "RN Source" temporary;
    begin
        Start('BeforeValidate');
        Source.Id := 1;
        Source.Insert();
        asserterror Source.Validate(Tag, 'x');
        CheckName('InjectedEventMethodScope');
    end;

    // The error of a page validation holds the text.
    [Test]
    procedure Page_BeforeValidate()
    var
        Card: TestPage "RN Card";
    begin
        Start('PageBefore');
        Card.OpenNew();
        asserterror Card.Tag.SetValue('x');
        if StrPos(GetLastErrorText(), 'inside the call to ''InjectedEventMethodScope'' when') = 0 then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    // The error of a page validation holds the text.
    [Test]
    procedure Page_AfterValidate()
    var
        Card: TestPage "RN Card";
    begin
        Start('PageAfter');
        Card.OpenNew();
        asserterror Card.Tag.SetValue('x');
        if StrPos(GetLastErrorText(), 'inside the call to ''InjectedEventMethodScope'' when') = 0 then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure Database_ValidateByTestMethod()
    var
        Source: Record "RN Source";
    begin
        Start('');
        asserterror Source.Validate(Tag, 'x');
        CheckName('InjectedEventMethodScope');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Database_InsertByHandler()
    begin
        RunReport('insert', 'InjectedEventMethodScope');
    end;

    [Test]
    [HandlerFunctions('PageOk,ConfirmUsesTry')]
    procedure Handler_ConfirmHandler()
    begin
        RunReport('confirm', 'PageOk');
    end;

    [Test]
    [HandlerFunctions('MessageUsesTry')]
    procedure Test_MessageHandler()
    begin
        Start('');
        asserterror Message('m');
        CheckName('Test_MessageHandler');
    end;

    // The code has no prefix, unlike any other error out of a ConfirmHandler.
    [Test]
    [HandlerFunctions('ConfirmUsesTry')]
    procedure Test_ConfirmHandler()
    begin
        Start('');
        asserterror if Confirm('c') then;
        CheckName('Test_ConfirmHandler');
    end;

    [Test]
    [HandlerFunctions('PageOk,FilterWrites')]
    procedure Handler_FilterPage()
    begin
        RunReportNoTransaction('filter');
    end;

    [Test]
    [HandlerFunctions('PageOk,SettingsWrite')]
    procedure Handler_SessionSettings()
    begin
        RunReportNoTransaction('settings');
    end;

    [Test]
    [HandlerFunctions('PageOk,SecondWrites')]
    procedure Handler_ReportHandler()
    begin
        RunReportNoTransaction('report');
    end;

    // A used Codeunit.Run traps the error, which main does only where it knows the name.
    [Test]
    procedure Unread_GuardedRun()
    begin
        Start('');
        if Codeunit.Run(Codeunit::"RN Guarded") then
            Error('the run succeeded');
    end;

    // Not measured: another trigger as the caller. The text is refused, as on main.
    [Test]
    procedure Unmeasured_TableTrigger()
    var
        Row: Record "RN Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Start('');
        asserterror Row.Modify(true);
        CheckName('OnModify');
    end;

    local procedure Start(Place: Text)
    var
        Holder: Codeunit "RN Place";
    begin
        Holder.Set(Place);
        Commit();
        ClearLastError();
    end;

    local procedure RunReport(Place: Text; Name: Text)
    begin
        Start(Place);
        asserterror Report.Run(Report::"RN Report");
        CheckName(Name);
    end;

    local procedure RunReportNoTransaction(Place: Text)
    begin
        Start(Place);
        asserterror Report.Run(Report::"RN Report");
        if GetLastErrorCode() <> 'DB:BWTMissing' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure CheckName(Name: Text)
    var
        Row: Record "RN Row";
    begin
        if GetLastErrorCode() <> 'TryFunctionWrite' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if GetLastErrorText() <> StrSubstNo('Call to the function ''INSERT'' is not allowed inside the call to ''%1'' when it is used as a TryFunction.', Name) then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if Row.Get(2) then
            Error('the row is there');
    end;

    local procedure LevelOne(Deeper: Boolean)
    begin
        LevelTwo(Deeper);
    end;

    local procedure LevelTwo(Deeper: Boolean)
    var
        Writer: Codeunit "RN Writer";
    begin
        if Deeper then
            LevelThree()
        else
            if Writer.TryWrite() then;
    end;

    local procedure InsertSource()
    var
        Source: Record "RN Source";
    begin
        Source.Insert();
    end;

    local procedure LevelThree()
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;

    local procedure WriteRow()
    var
        Row: Record "RN Row";
    begin
        Row.Id := 2;
        Row.Insert();
    end;

    [RequestPageHandler]
    procedure PageOk(var RequestPage: TestRequestPage "RN Report")
    var
        Place: Codeunit "RN Place";
        Writer: Codeunit "RN Writer";
        Settings: SessionSettings;
        Builder: FilterPageBuilder;
        Source: Record "RN Source" temporary;
    begin
        case Place.Get() of
            'two':
                LevelOne(false);
            'three':
                LevelOne(true);
            'other':
                Writer.LevelOne();
            'plain':
                Writer.RaisePlain();
            'isolated':
                Writer.RaiseIsolated();
            'message':
                Message('m');
            'confirm':
                if Confirm('c') then;
            'insert':
                Source.Insert(true);
            'filter':
                begin
                    Builder.AddTable('Row', Database::"RN Row");
                    Builder.RunModal();
                end;
            'settings':
                Settings.RequestSessionUpdate(false);
            'report':
                Report.Run(Report::"RN Second");
        end;
        RequestPage.OK().Invoke();
    end;

    [MessageHandler]
    procedure MessageUsesTry(Text: Text[1024])
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;

    [ConfirmHandler]
    procedure ConfirmUsesTry(Question: Text[1024]; var Reply: Boolean)
    var
        Writer: Codeunit "RN Writer";
    begin
        if Writer.TryWrite() then;
    end;

    [FilterPageHandler]
    procedure FilterWrites(var Filtered: RecordRef): Boolean
    begin
        WriteRow();
        exit(true);
    end;

    [SessionSettingsHandler]
    procedure SettingsWrite(var Settings: SessionSettings): Boolean
    begin
        WriteRow();
        exit(false);
    end;

    [ReportHandler]
    procedure SecondWrites(var Second: Report "RN Second")
    begin
        WriteRow();
    end;
}

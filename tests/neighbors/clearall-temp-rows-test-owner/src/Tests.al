codeunit 78660 "NCA Issue Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    local procedure Initialize()
    begin
        ClearAll();
    end;

    [Test]
    procedure TestOwner_SaveBetweenTwoInitialize()
    begin
        Initialize();
        Store.Save();
        Initialize();
        Check('rows=1 saved=0 num=0 setup', Store.State());
    end;

    [Test]
    procedure TestOwner_ClearAllTwice()
    begin
        Store.Save();
        ClearAll();
        Store.Save();
        ClearAll();
        // The test codeunit's store still holds the row of the test before.
        Check('rows=3 saved=0 num=0 setup', Store.State());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 78661 "NCA Handler Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    [Test]
    [HandlerFunctions('ClearsInConfirm')]
    procedure TestOwner_ClearAllInHandler()
    begin
        Store.Save();
        if Confirm('clear?') then;
        if Store.State() <> 'rows=1 saved=0 num=0 setup' then
            Error(Store.State());
    end;

    [ConfirmHandler]
    procedure ClearsInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        ClearAll();
        Reply := true;
    end;
}

codeunit 78662 "NCA Shape Tests"
{
    Subtype = Test;

    [Test]
    procedure Variables_Unused() begin Check(0, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure Dialog_Open() begin Check(1, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure PageVariable_OwnProcedure() begin Check(2, 'rows=1 page=0 report=0'); end;
    [Test]
    procedure ReportVariable_OwnProcedure() begin Check(3, 'rows=1 page=0 report=0'); end;

    [Test]
    [HandlerFunctions('PageRan')]
    procedure Refused_PageVariable_Ran() begin Check(4, ''); end;
    [Test]
    procedure Refused_PageVariable_SetRecord() begin Check(5, ''); end;
    [Test]
    procedure Refused_PageVariable_SetTableView() begin Check(6, ''); end;
    [Test]
    procedure Refused_ReportVariable_SetTableView() begin Check(7, ''); end;
    [Test]
    procedure Refused_PageVariable_BoundCodeunit() begin Check(8, ''); end;
    [Test]
    procedure Refused_PageVariable_SharedTempTable() begin Check(9, ''); end;
    [Test]
    procedure Refused_Store_SharedTempTable() begin Check(10, ''); end;

    [Test]
    procedure Refused_SecondHolder()
    var
        Owner: Codeunit "NCA Second Holder Owner";
    begin
        if Owner.Run() = '' then
            Error('no state');
    end;

    [Test]
    procedure Refused_XmlPortVariable()
    var
        Owner: Codeunit "NCA XmlPort Owner";
    begin
        Owner.Run();
    end;

    local procedure Check(What: Integer; Expected: Text)
    var
        Owner: Codeunit "NCA Owner";
        Actual: Text;
    begin
        Actual := Owner.Run(What);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [PageHandler]
    procedure PageRan(var P: TestPage "NCA Page")
    begin
    end;
}

codeunit 78663 "NCA Kind Tests"
{
    Subtype = Test;

    [Test]
    procedure ReportArray_FirstUsed() begin Check(1); end;
    [Test]
    procedure PageArray_FirstUsed() begin Check(2); end;
    [Test]
    procedure Dialog_WithField() begin Check(3); end;
    [Test]
    procedure BooleanListAndDictionaries() begin Check(4); end;

    local procedure Check(What: Integer)
    var
        Owner: Codeunit "NCA Kind Owner";
        Actual: Text;
    begin
        Actual := Owner.Run(What);
        if Actual <> 'rows=1 num=0 report=0 page=0 bools=0' then
            Error(Actual);
    end;
}

codeunit 78664 "NCA Message Handler Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    [Test]
    [HandlerFunctions('ClearsInMessage')]
    procedure TestOwner_ClearAllInMessageHandler()
    begin
        Store.Save();
        Message('clear');
        if Store.State() <> 'rows=1 saved=0 num=0 setup' then
            Error(Store.State());
    end;

    [MessageHandler]
    procedure ClearsInMessage(Msg: Text[1024])
    begin
        ClearAll();
    end;
}

codeunit 78665 "NCA StrMenu Handler Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    [Test]
    [HandlerFunctions('ClearsInMenu')]
    procedure TestOwner_ClearAllInStrMenuHandler()
    begin
        Store.Save();
        if StrMenu('a,b') = 1 then;
        if Store.State() <> 'rows=1 saved=0 num=0 setup' then
            Error(Store.State());
    end;

    [StrMenuHandler]
    procedure ClearsInMenu(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        ClearAll();
        Choice := 1;
    end;
}

// The finding of the finish run: ClearAll() in a handler where the store holds no temporary rows is the call main ran.
codeunit 78666 "NCA Handler No Rows Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Setup Store";

    [Test]
    [HandlerFunctions('ClearsInConfirm')]
    procedure HandlerClearAll_StoreWithoutRows()
    begin
        if Confirm('clear?') then;
        if Store.State() <> 'rows=0 saved=0 num=0 setup' then
            Error(Store.State());
    end;

    [ConfirmHandler]
    procedure ClearsInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        ClearAll();
        Reply := true;
    end;
}

codeunit 78667 "NCA Walk Single Unused Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Store";
        Second: Codeunit "NCA Walk Report Store";

    [Test]
    procedure WalkSingleUnused()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 report=0') or (After <> 'num=0 report=0, num=0 report=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78668 "NCA Walk Single Proc Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Store";
        Second: Codeunit "NCA Walk Report Store";

    [Test]
    procedure WalkSingleProc()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseProcedure();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 report=5') or (After <> 'num=0 report=0, num=0 report=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78669 "NCA Walk Single ReqPage Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Store";
        Second: Codeunit "NCA Walk Report Store";

    [Test]
    procedure WalkSingleReqPage()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseRequestPage();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 report=5') or (After <> 'num=0 report=0, num=0 report=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78670 "NCA Walk Single Run Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Store";
        Second: Codeunit "NCA Walk Report Store";

    [Test]
    procedure WalkSingleRun()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseRun();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 report=0') or (After <> 'num=0 report=0, num=0 report=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78671 "NCA Walk Array Unused Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Array Store";
        Second: Codeunit "NCA Walk Report Array Store";

    [Test]
    procedure WalkArrayUnused()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 first=0 second=0') or (After <> 'num=0 first=0 second=0, num=0 first=0 second=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78672 "NCA Walk Array Proc Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Array Store";
        Second: Codeunit "NCA Walk Report Array Store";

    [Test]
    procedure WalkArrayProc()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseProcedure();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 first=5 second=6') or (After <> 'num=0 first=0 second=0, num=0 first=0 second=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78673 "NCA Walk Array ReqPage Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Array Store";
        Second: Codeunit "NCA Walk Report Array Store";

    [Test]
    procedure WalkArrayReqPage()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseRequestPage();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 first=5 second=6') or (After <> 'num=0 first=0 second=0, num=0 first=0 second=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78674 "NCA Walk Array Run Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Array Store";
        Second: Codeunit "NCA Walk Report Array Store";

    [Test]
    procedure WalkArrayRun()
    var
        Before: Text;
        After: Text;
    begin
        Second := First;
        First.Prime();
        First.UseRun();
        Before := Second.State();
        ClearAll();
        After := First.State() + ', ' + Second.State();
        if (Before <> 'num=3 first=0 second=0') or (After <> 'num=0 first=0 second=0, num=0 first=0 second=0') then
            Error('before[%1] after[%2]', Before, After);
    end;
}

codeunit 78677 "NCA Shared Two Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Shared Store";
        Second: Codeunit "NCA Shared Store";

    [Test]
    procedure TwoGlobals()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Second := First;
        First.Prime(3);
        Before := First.State() + ' ' + Second.State();
        ClearAll();
        After := First.State() + ' ' + Second.State();
        First.Prime(7);
        Linked := First.State() + ' ' + Second.State();
        if (Before <> 'num=3 num=3') or (After <> 'num=0 num=0') or (Linked <> 'num=7 num=7') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78678 "NCA Shared Three Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Shared Store";
        Second: Codeunit "NCA Shared Store";
        Third: Codeunit "NCA Shared Store";

    [Test]
    procedure ThreeGlobals()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Second := First;
        Third := First;
        First.Prime(3);
        Before := First.State() + ' ' + Second.State() + ' ' + Third.State();
        ClearAll();
        After := First.State() + ' ' + Second.State() + ' ' + Third.State();
        Third.Prime(7);
        Linked := First.State() + ' ' + Second.State() + ' ' + Third.State();
        if (Before <> 'num=3 num=3 num=3') or (After <> 'num=0 num=0 num=0') or (Linked <> 'num=7 num=7 num=7') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78679 "NCA Shared Root Node Tests"
{
    Subtype = Test;

    var
        Root: Codeunit "NCA Shared Root";
        Node: Codeunit "NCA Shared Store";

    [Test]
    procedure RootThenNode()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Root.Link(Node);
        Root.Prime(3);
        Node.Prime(4);
        Before := Root.State() + ' ' + Node.State();
        ClearAll();
        After := Root.State() + ' ' + Node.State();
        Node.Prime(7);
        Linked := Root.State() + ' ' + Node.State();
        if (Before <> 'root=3 node[num=4] num=4') or (After <> 'root=0 node[num=0] num=0') or (Linked <> 'root=0 node[num=7] num=7') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78680 "NCA Shared Node Root Tests"
{
    Subtype = Test;

    var
        Node: Codeunit "NCA Shared Store";
        Root: Codeunit "NCA Shared Root";

    [Test]
    procedure NodeThenRoot()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Root.Link(Node);
        Root.Prime(3);
        Node.Prime(4);
        Before := Node.State() + ' ' + Root.State();
        ClearAll();
        After := Node.State() + ' ' + Root.State();
        Node.Prime(7);
        Linked := Node.State() + ' ' + Root.State();
        if (Before <> 'num=4 root=3 node[num=4]') or (After <> 'num=0 root=0 node[num=0]') or (Linked <> 'num=7 root=0 node[num=7]') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78681 "NCA Shared Face Store Tests"
{
    Subtype = Test;

    var
        Face: Interface "NCA Shared Face";
        Store: Codeunit "NCA Shared Store";

    [Test]
    procedure InterfaceThenCodeunit()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Face := Store;
        Store.Prime(3);
        Before := Face.State() + ' ' + Store.State();
        ClearAll();
        After := Face.State() + ' ' + Store.State();
        Store.Prime(7);
        Linked := Face.State() + ' ' + Store.State();
        if (Before <> 'num=3 num=3') or (After <> 'num=0 num=0') or (Linked <> 'num=7 num=7') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78682 "NCA Shared Store Face Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "NCA Shared Store";
        Face: Interface "NCA Shared Face";

    [Test]
    procedure CodeunitThenInterface()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Face := Store;
        Store.Prime(3);
        Before := Store.State() + ' ' + Face.State();
        ClearAll();
        After := Store.State() + ' ' + Face.State();
        Store.Prime(7);
        Linked := Store.State() + ' ' + Face.State();
        if (Before <> 'num=3 num=3') or (After <> 'num=0 num=0') or (Linked <> 'num=7 num=7') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

codeunit 78683 "NCA Shared Report Tests"
{
    Subtype = Test;

    var
        First: Codeunit "NCA Walk Report Store";
        Second: Codeunit "NCA Walk Report Store";

    [Test]
    procedure ReportStoreLinked()
    var
        Before: Text;
        After: Text;
        Linked: Text;
    begin
        Second := First;
        First.Prime();
        First.UseProcedure();
        Before := First.State() + ' ' + Second.State();
        ClearAll();
        After := First.State() + ' ' + Second.State();
        First.UseProcedure();
        Linked := First.State() + ' ' + Second.State();
        if (Before <> 'num=3 report=5 num=3 report=5') or (After <> 'num=0 report=0 num=0 report=0') or (Linked <> 'num=0 report=5 num=0 report=5') then
            Error('before[%1] after[%2] linked[%3]', Before, After, Linked);
    end;
}

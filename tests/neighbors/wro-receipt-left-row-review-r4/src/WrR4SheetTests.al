codeunit 50121 "WR4 Sheet Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "WR4 Log";
        Out: Text;
        Steps: Text;
        Wrong: Text;

    // A header control over a variable that OnAfterGetRecord sets.
    // Business Central shows the value of the row the page stands on (al-runner issue 11905); the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderWsHandler')]
    procedure HeaderWs()
    begin
        Row(Page::"WR4 HeaderWs", 'B1', 'xnxp', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nxn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|x= B2/B1:|n= B3/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nx', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nfp', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|p= B1/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'xnxpx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|x= B1/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nu', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B3', 'pxn', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|x= B2/B2:|n= B3/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B2', 'u', 'open= B2/B2:B2 B3 B2|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B3', 'pu', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'onxp', 'open= B1/B1:B1 B2 B3 B1|o= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|end=');
        Row(Page::"WR4 HeaderWs", 'B1', 'nw', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|No/Yes|w= B2/B1:|end=');
        Check();
    end;

    // The same without a repeater.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('PlainWsHandler')]
    procedure PlainWs()
    begin
        Row(Page::"WR4 PlainWs", 'B1', 'xnxp', 'open= B1/B1:B1|x= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nxn', 'open= B1/B1:B1|n=B2 B2/B2:|x= B2/B2:|n=B3 B3/B3:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nx', 'open= B1/B1:B1|n=B2 B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nf', 'open= B1/B1:B1|n=B2 B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nnn', 'open= B1/B1:B1|n=B2 B2/B2:|n=B3 B3/B3:|n= B3/B3:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nfp', 'open= B1/B1:B1|n=B2 B2/B2:|f=B2 B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'xnxpx', 'open= B1/B1:B1|x= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|x= B1/B1:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nu', 'open= B1/B1:B1|n=B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainWs", 'B3', 'pxn', 'open= B3/B3:B3|p=B2 B2/B2:|x= B2/B2:|n=B3 B3/B3:|end=');
        Row(Page::"WR4 PlainWs", 'B2', 'u', 'open= B2/B2:B2|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainWs", 'B3', 'pu', 'open= B3/B3:B3|p=B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'onxp', 'open= B1/B1:B1|o= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainWs", 'B1', 'nw', 'open= B1/B1:B1|n=B2 B2/B2:|No/Yes|w= B2/B2:|end=');
        Check();
    end;

    // The same on a page that offers the new line, one step after the open. The page keeps the result of main.
    [Test]
    [HandlerFunctions('NewLineWsHandler')]
    procedure NewLineWs()
    begin
        Row(Page::"WR4 NewLineWs", 'B1', 'n', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|end=');
        Row(Page::"WR4 NewLineWs", 'B3', 'p', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|end=');
        Check();
    end;

    // A control of the repeater over that variable: the values of BC 28.5.
    [Test]
    [HandlerFunctions('RowWsHandler')]
    procedure RowWs()
    begin
        Row(Page::"WR4 RowWs", 'B1', 'xnxp', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x=B2 B2/B2:|p= B1/B1:|end=B1');
        Row(Page::"WR4 RowWs", 'B1', 'nxn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|x=B2 B2/B2:|n= B3/B3:|end=B3');
        Row(Page::"WR4 RowWs", 'B1', 'nx', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|x=B2 B2/B2:|end=');
        Row(Page::"WR4 RowWs", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2 B3 B2 B1 B2/B2:|end=B2');
        Row(Page::"WR4 RowWs", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=B3');
        Row(Page::"WR4 RowWs", 'B1', 'nfp', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2 B3 B2 B1 B2/B2:|p= B1/B1:|end=');
        Row(Page::"WR4 RowWs", 'B1', 'xnxpx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x=B2 B2/B2:|p= B1/B1:|x=B1 B1/B1:|end=');
        Check();
    end;

    // The two rows where the runner reads other rows than BC 28.5: CurrPage.Update(true), and a page opened on the last row.
    [Test]
    [HandlerFunctions('RowWsHandler')]
    procedure RowWs_Issue11905()
    begin
        Row(Page::"WR4 RowWs", 'B1', 'nu', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|u=B2 B2 B3 B2 B1 B2/B2:|end=B2');
        Row(Page::"WR4 RowWs", 'B3', 'pxn', 'open= B3/B3:B3 B2 B1|p= B2/B2:|x=B2 B2/B2:|n= B3/B3:|end=B3');
        Check();
    end;

    // A header control over a variable that OnAfterGetRecord sets.
    // Business Central shows the value of the row the page stands on (al-runner issue 11905); the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListHandler')]
    procedure HeaderList()
    begin
        Row(Page::"WR4 HeaderList", 'B1', 'xnxp', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nxn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|x= B2/B1:|n= B3/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nx', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nfp', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|p= B1/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'xnxpx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|x= B1/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nu', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B3', 'pxn', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|x= B2/B2:|n= B3/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B2', 'u', 'open= B2/B2:B2 B3 B2|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B3', 'pu', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'onxp', 'open= B1/B1:B1 B2 B3 B1|o= B1/B1:|n= B2/B1:|x= B2/B1:|p= B1/B1:|end=');
        Row(Page::"WR4 HeaderList", 'B1', 'nw', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|No/Yes|w= B2/B1:|end=');
        Check();
    end;

    // The same without a repeater.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('PlainListHandler')]
    procedure PlainList()
    begin
        Row(Page::"WR4 PlainList", 'B1', 'xnxp', 'open= B1/B1:B1|x= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nxn', 'open= B1/B1:B1|n=B2 B2/B2:|x= B2/B2:|n=B3 B3/B3:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nx', 'open= B1/B1:B1|n=B2 B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nf', 'open= B1/B1:B1|n=B2 B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nnn', 'open= B1/B1:B1|n=B2 B2/B2:|n=B3 B3/B3:|n= B3/B3:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nfp', 'open= B1/B1:B1|n=B2 B2/B2:|f=B2 B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'xnxpx', 'open= B1/B1:B1|x= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|x= B1/B1:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nu', 'open= B1/B1:B1|n=B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainList", 'B3', 'pxn', 'open= B3/B3:B3|p=B2 B2/B2:|x= B2/B2:|n=B3 B3/B3:|end=');
        Row(Page::"WR4 PlainList", 'B2', 'u', 'open= B2/B2:B2|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainList", 'B3', 'pu', 'open= B3/B3:B3|p=B2 B2/B2:|u=B2 B2/B2:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'onxp', 'open= B1/B1:B1|o= B1/B1:|n=B2 B2/B2:|x= B2/B2:|p=B1 B1/B1:|end=');
        Row(Page::"WR4 PlainList", 'B1', 'nw', 'open= B1/B1:B1|n=B2 B2/B2:|No/Yes|w= B2/B2:|end=');
        Check();
    end;

    // The same on a page that offers the new line, one step after the open. The page keeps the result of main.
    [Test]
    [HandlerFunctions('NewLineListHandler')]
    procedure NewLineList()
    begin
        Row(Page::"WR4 NewLineList", 'B1', 'n', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|end=');
        Row(Page::"WR4 NewLineList", 'B3', 'p', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|end=');
        Check();
    end;

    // A control of the repeater over that variable: the values of BC 28.5.
    [Test]
    [HandlerFunctions('RowListHandler')]
    procedure RowList()
    begin
        Row(Page::"WR4 RowList", 'B1', 'xnxp', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x=B2 B2/B2:|p= B1/B1:|end=B1');
        Row(Page::"WR4 RowList", 'B1', 'nxn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|x=B2 B2/B2:|n= B3/B3:|end=B3');
        Row(Page::"WR4 RowList", 'B1', 'nx', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|x=B2 B2/B2:|end=');
        Row(Page::"WR4 RowList", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2 B3 B2 B1 B2/B2:|end=B2');
        Row(Page::"WR4 RowList", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=B3');
        Row(Page::"WR4 RowList", 'B1', 'nfp', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2 B3 B2 B1 B2/B2:|p= B1/B1:|end=');
        Row(Page::"WR4 RowList", 'B1', 'xnxpx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x=B2 B2/B2:|p= B1/B1:|x=B1 B1/B1:|end=');
        Check();
    end;

    // The two rows where the runner reads other rows than BC 28.5: CurrPage.Update(true), and a page opened on the last row.
    [Test]
    [HandlerFunctions('RowListHandler')]
    procedure RowList_Issue11905()
    begin
        Row(Page::"WR4 RowList", 'B1', 'nu', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|u=B2 B2 B3 B2 B1 B2/B2:|end=B2');
        Row(Page::"WR4 RowList", 'B3', 'pxn', 'open= B3/B3:B3 B2 B1|p= B2/B2:|x=B2 B2/B2:|n= B3/B3:|end=B3');
        Check();
    end;

    // The header control shows an expression over the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderExprHandler')]
    procedure HeaderExpr()
    begin
        Row(Page::"WR4 HeaderExpr", 'B1', 'xnx', 'open= B1/VB1:B1 B2 B3 B1|x= B1/VB1:|n= B2/VB1:|x= B2/VB1:|end=');
        Row(Page::"WR4 HeaderExpr", 'B1', 'nnn', 'open= B1/VB1:B1 B2 B3 B1|n= B2/VB1:|n= B3/VB1:|n= B3/VB1:|end=');
        Check();
    end;

    // The header control shows a procedure that reads the variable, which another procedure sets by var.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderProcHandler')]
    procedure HeaderProc()
    begin
        Row(Page::"WR4 HeaderProc", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderProc", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderProc", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The header control shows a field of a record variable that OnAfterGetRecord assigns.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderRecordVarHandler')]
    procedure HeaderRecordVar()
    begin
        Row(Page::"WR4 HeaderRecordVar", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderRecordVar", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderRecordVar", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // A property of a header control reads the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderEnabledHandler')]
    procedure HeaderEnabled()
    begin
        Row(Page::"WR4 HeaderEnabled", 'B1', 'xnxpx', 'open= B1/Yes:B1 B2 B3 B1|x= B1/Yes:|n= B2/Yes:|x= B2/Yes:|p= B1/Yes:|x= B1/Yes:|end=');
        Row(Page::"WR4 HeaderEnabled", 'B1', 'nfp', 'open= B1/Yes:B1 B2 B3 B1|n= B2/Yes:|f=B2 B2/No:|p= B1/No:|end=');
        Row(Page::"WR4 HeaderEnabled", 'B3', 'pxn', 'open= B3/Yes:B3|p=B2 B3 B2 B2/No:|x= B2/No:|n= B3/No:|end=');
        Check();
    end;

    // A property of a group reads the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('GroupVisibleHandler')]
    procedure GroupVisible()
    begin
        Row(Page::"WR4 GroupVisible", 'B1', 'xnxpx', 'open= B1/Yes:B1 B2 B3 B1|x= B1/Yes:|n= B2/Yes:|x= B2/Yes:|p= B1/Yes:|x= B1/Yes:|end=');
        Row(Page::"WR4 GroupVisible", 'B1', 'nfp', 'open= B1/Yes:B1 B2 B3 B1|n= B2/Yes:|f=B2 B2/No:|p= B1/No:|end=');
        Row(Page::"WR4 GroupVisible", 'B3', 'pxn', 'open= B3/Yes:B3|p=B2 B3 B2 B2/No:|x= B2/No:|n= B3/No:|end=');
        Check();
    end;

    // A property of an action reads the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('ActionEnabledHandler')]
    procedure ActionEnabled()
    begin
        Row(Page::"WR4 ActionEnabled", 'B1', 'xnxpx', 'open= B1/Yes:B1 B2 B3 B1|x= B1/Yes:|n= B2/Yes:|x= B2/Yes:|p= B1/Yes:|x= B1/Yes:|end=');
        Row(Page::"WR4 ActionEnabled", 'B1', 'nfp', 'open= B1/Yes:B1 B2 B3 B1|n= B2/Yes:|f=B2 B2/No:|p= B1/No:|end=');
        Row(Page::"WR4 ActionEnabled", 'B3', 'pxn', 'open= B3/Yes:B3|p=B2 B3 B2 B2/No:|x= B2/No:|n= B3/No:|end=');
        Check();
    end;

    // DataCaptionExpression of a List reads the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('DataCaptionHandler')]
    procedure DataCaption()
    begin
        Row(Page::"WR4 DataCaption", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 DataCaption", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 DataCaption", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=');
        Check();
    end;

    // A header control of a page extension reads the variable of the page.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('ExtHeaderHandler')]
    procedure ExtHeader()
    begin
        Row(Page::"WR4 ExtHeader", 'B1', 'xnx', 'open= B1/EB1:B1 B2 B3 B1|x= B1/EB1:|n= B2/EB1:|x= B2/EB1:|end=');
        Row(Page::"WR4 ExtHeader", 'B1', 'nf', 'open= B1/EB1:B1 B2 B3 B1|n= B2/EB1:|f=B2 B2/EB2:|end=');
        Row(Page::"WR4 ExtHeader", 'B1', 'nnn', 'open= B1/EB1:B1 B2 B3 B1|n= B2/EB1:|n= B3/EB1:|n= B3/EB1:|end=');
        Check();
    end;

    // OnAfterGetRecord of a page extension.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('ExtTriggerHandler')]
    procedure ExtTrigger()
    begin
        Row(Page::"WR4 ExtTrigger", 'B1', 'xnxpx', 'open= B1/EB1:B1 B2 B3 B1|x= B1/EB1:|n= B2/EB2:|x= B2/EB2:|p= B1/EB1:|x= B1/EB1:|end=');
        Row(Page::"WR4 ExtTrigger", 'B1', 'nfp', 'open= B1/EB1:B1 B2 B3 B1|n= B2/EB2:|f=B2 B2/EB2:|p= B1/EB1:|end=');
        Row(Page::"WR4 ExtTrigger", 'B3', 'pxn', 'open= B3/EB3:B3|p=B2 B3 B2 B2/EB2:|x= B2/EB2:|n= B3/EB3:|end=');
        Check();
    end;

    // A header control over a field of Rec that OnAfterGetRecord does not set: the reads of the assumption.
    [Test]
    [HandlerFunctions('HeaderRecExprHandler')]
    procedure HeaderRecExpr()
    begin
        Row(Page::"WR4 HeaderRecExpr", 'B1', 'xnx', 'open= B1/RB1:B1 B2 B3 B1|x= B1/RB1:|n= B2/RB2:|x=B2 B2/RB2:|end=');
        Row(Page::"WR4 HeaderRecExpr", 'B1', 'nf', 'open= B1/RB1:B1 B2 B3 B1|n= B2/RB2:|f=B2 B2 B3 B2 B1 B2/RB2:|end=B2');
        Row(Page::"WR4 HeaderRecExpr", 'B1', 'nnn', 'open= B1/RB1:B1 B2 B3 B1|n= B2/RB2:|n= B3/RB3:|n= B3/RB3:|end=B3');
        Check();
    end;

    // OnAfterGetRecord sets a field of Rec, shown in the header.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderRecFieldHandler')]
    procedure HeaderRecField()
    begin
        Row(Page::"WR4 HeaderRecField", 'B1', 'xnxpx', 'open= B1/NB1:B1 B2 B3 B1|x= B1/NB1:|n= B2/NB2:|x= B2/NB2:|p= B1/NB1:|x= B1/NB1:|end=');
        Row(Page::"WR4 HeaderRecField", 'B1', 'nfp', 'open= B1/NB1:B1 B2 B3 B1|n= B2/NB2:|f=B2 B2/NB2:|p= B1/NB1:|end=');
        Row(Page::"WR4 HeaderRecField", 'B3', 'pxn', 'open= B3/NB3:B3|p=B2 B3 B2 B2/NB2:|x= B2/NB2:|n= B3/NB3:|end=');
        Check();
    end;

    // OnAfterGetRecord sets a field of Rec, shown in the repeater.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('RowRecFieldHandler')]
    procedure RowRecField()
    begin
        Row(Page::"WR4 RowRecField", 'B1', 'xnxpx', 'open= B1/NB1:B1 B2 B3 B1|x= B1/NB1:|n= B2/NB2:|x= B2/NB2:|p= B1/NB1:|x= B1/NB1:|end=');
        Row(Page::"WR4 RowRecField", 'B1', 'nfp', 'open= B1/NB1:B1 B2 B3 B1|n= B2/NB2:|f=B2 B2/NB2:|p= B1/NB1:|end=');
        Row(Page::"WR4 RowRecField", 'B3', 'pxn', 'open= B3/NB3:B3|p=B2 B3 B2 B2/NB2:|x= B2/NB2:|n= B3/NB3:|end=');
        Check();
    end;

    // The same, set by a procedure of the table.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('RowRecProcHandler')]
    procedure RowRecProc()
    begin
        Row(Page::"WR4 RowRecProc", 'B1', 'xnxpx', 'open= B1/NB1:B1 B2 B3 B1|x= B1/NB1:|n= B2/NB2:|x= B2/NB2:|p= B1/NB1:|x= B1/NB1:|end=');
        Row(Page::"WR4 RowRecProc", 'B1', 'nfp', 'open= B1/NB1:B1 B2 B3 B1|n= B2/NB2:|f=B2 B2/NB2:|p= B1/NB1:|end=');
        Row(Page::"WR4 RowRecProc", 'B3', 'pxn', 'open= B3/NB3:B3|p=B2 B3 B2 B2/NB2:|x= B2/NB2:|n= B3/NB3:|end=');
        Check();
    end;

    // OnAfterGetRecord runs ClearAll(), and the repeater shows the variable.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('RowClearAllHandler')]
    procedure RowClearAll()
    begin
        Row(Page::"WR4 RowClearAll", 'B1', 'xnxpx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x= B2/B2:|p= B1/B1:|x= B1/B1:|end=');
        Row(Page::"WR4 RowClearAll", 'B1', 'nfp', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2/B2:|p= B1/B1:|end=');
        Row(Page::"WR4 RowClearAll", 'B3', 'pxn', 'open= B3/B3:B3|p=B2 B3 B2 B2/B2:|x= B2/B2:|n= B3/B3:|end=');
        Check();
    end;

    // A property of a repeater control reads the variable: the reads of the assumption.
    [Test]
    [HandlerFunctions('RowEditableHandler')]
    procedure RowEditable()
    begin
        Row(Page::"WR4 RowEditable", 'B1', 'xnxpx', 'open= B1/Yes:B1 B2 B3 B1|x= B1/Yes:|n= B2/No:|x=B2 B2/No:|p= B1/Yes:|x=B1 B1/Yes:|end=');
        Row(Page::"WR4 RowEditable", 'B1', 'nfp', 'open= B1/Yes:B1 B2 B3 B1|n= B2/No:|f=B2 B2 B3 B2 B1 B2/No:|p= B1/Yes:|end=');
        Row(Page::"WR4 RowEditable", 'B3', 'pxn', 'open= B3/Yes:B3|p=B2 B3 B2 B2/No:|x= B2/No:|n= B3/Yes:|end=B3');
        Check();
    end;

    // The header control shows an element of a List that OnAfterGetRecord hands to a procedure without var, which sets it.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListArgHandler')]
    procedure HeaderListArg()
    begin
        Row(Page::"WR4 HeaderListArg", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListArg", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListArg", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The same List, set through another variable it is assigned to.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListCopyHandler')]
    procedure HeaderListCopy()
    begin
        Row(Page::"WR4 HeaderListCopy", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListCopy", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListCopy", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The header control shows the value of a Codeunit that OnAfterGetRecord hands to a procedure without var, which sets it.
    // The value itself is refused after Next, on main too; the rows compare the reads.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderCuArgHandler')]
    procedure HeaderCuArg()
    begin
        Row(Page::"WR4 HeaderCuArg", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 HeaderCuArg", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderCuArg", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=');
        Check();
    end;

    // The same Codeunit, set through another variable it is assigned to.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderCuCopyHandler')]
    procedure HeaderCuCopy()
    begin
        Row(Page::"WR4 HeaderCuCopy", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 HeaderCuCopy", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderCuCopy", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=');
        Check();
    end;

    // The same Codeunit, handed to an Interface parameter.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderCuInterfaceHandler')]
    procedure HeaderCuInterface()
    begin
        Row(Page::"WR4 HeaderCuInterface", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B2:|x= B2/B2:|end=');
        Row(Page::"WR4 HeaderCuInterface", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderCuInterface", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B2:|n= B3/B3:|n= B3/B3:|end=');
        Check();
    end;

    // The header control shows an element of a List that OnAfterGetRecord sets through the return value of a procedure.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListReturnHandler')]
    procedure HeaderListReturn()
    begin
        Row(Page::"WR4 HeaderListReturn", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListReturn", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListReturn", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The header control shows an element of a List inside a List, which OnAfterGetRecord sets through the variable of a foreach.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListForeachHandler')]
    procedure HeaderListForeach()
    begin
        Row(Page::"WR4 HeaderListForeach", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListForeach", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListForeach", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The header control shows an element of a List that OnAfterGetRecord sets through the result of a conditional expression.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListChoiceHandler')]
    procedure HeaderListChoice()
    begin
        Row(Page::"WR4 HeaderListChoice", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListChoice", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListChoice", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The header control shows an element of a List that OnOpenPage also puts into a second page variable,
    // and OnAfterGetRecord sets the element through that one.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListAliasHandler')]
    procedure HeaderListAlias()
    begin
        Row(Page::"WR4 HeaderListAlias", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListAlias", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListAlias", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    // The same List, held by a variable of a page extension that shows it in a header control of its own.
    // Not measured on Business Central; the page keeps the result of main.
    [Test]
    [HandlerFunctions('HeaderListExtHandler')]
    procedure HeaderListExt()
    begin
        Row(Page::"WR4 HeaderListExt", 'B1', 'xnx', 'open= B1/B1:B1 B2 B3 B1|x= B1/B1:|n= B2/B1:|x= B2/B1:|end=');
        Row(Page::"WR4 HeaderListExt", 'B1', 'nf', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|f=B2 B2/B2:|end=');
        Row(Page::"WR4 HeaderListExt", 'B1', 'nnn', 'open= B1/B1:B1 B2 B3 B1|n= B2/B1:|n= B3/B1:|n= B3/B1:|end=');
        Check();
    end;

    local procedure Row(PageId: Integer; Start: Text; NewSteps: Text; Expected: Text)
    var
        TempLine: Record "WR4 Line" temporary;
        Doc: Integer;
        N: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 3 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                TempLine.Insert();
            end;
        TempLine.SetRange("Document No.", 'P2');
        TempLine.SetRange(Tag, Start);
        TempLine.FindFirst();
        TempLine.SetRange(Tag);
        Steps := NewSteps;
        Out := '';
        Log.Take();
        Page.RunModal(PageId, TempLine);
        Out += '|end=' + Log.Take();
        if Out <> Expected then
            Wrong += Start + ' ' + NewSteps + ' GOT ' + Out + '#';
    end;

    local procedure Check()
    var
        Rows: Text;
    begin
        Rows := Wrong;
        Wrong := '';
        if Rows <> '' then
            Error(Rows);
    end;

    local procedure Note(Before: Text; Shown: Text)
    begin
        Out += Before + ' ' + Shown + ':' + Log.Take();
    end;

    [ModalPageHandler]
    procedure HeaderWsHandler(var P: TestPage "WR4 HeaderWs")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'o':
                    P.OrderNoFld.SetValue('X');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
                'w':
                    Out += '|' + P.HW.Value() + '/' + P.HW.Value();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PlainWsHandler(var P: TestPage "WR4 PlainWs")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'o':
                    P.OrderNoFld.SetValue('X');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
                'w':
                    Out += '|' + P.HW.Value() + '/' + P.HW.Value();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NewLineWsHandler(var P: TestPage "WR4 NewLineWs")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowWsHandler(var P: TestPage "WR4 RowWs")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListHandler(var P: TestPage "WR4 HeaderList")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'o':
                    P.OrderNoFld.SetValue('X');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
                'w':
                    Out += '|' + P.HW.Value() + '/' + P.HW.Value();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PlainListHandler(var P: TestPage "WR4 PlainList")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'o':
                    P.OrderNoFld.SetValue('X');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
                'w':
                    Out += '|' + P.HW.Value() + '/' + P.HW.Value();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure NewLineListHandler(var P: TestPage "WR4 NewLineList")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowListHandler(var P: TestPage "WR4 RowList")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
                'u':
                    P.OrderNoFld.SetValue('U');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderExprHandler(var P: TestPage "WR4 HeaderExpr")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderProcHandler(var P: TestPage "WR4 HeaderProc")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderRecordVarHandler(var P: TestPage "WR4 HeaderRecordVar")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderEnabledHandler(var P: TestPage "WR4 HeaderEnabled")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + Format(P.HV.Enabled()));
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + Format(P.HV.Enabled()));
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure GroupVisibleHandler(var P: TestPage "WR4 GroupVisible")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + Format(P.HV.Visible()));
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + Format(P.HV.Visible()));
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ActionEnabledHandler(var P: TestPage "WR4 ActionEnabled")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + Format(P.Act.Enabled()));
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + Format(P.Act.Enabled()));
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure DataCaptionHandler(var P: TestPage "WR4 DataCaption")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.Tag.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.Tag.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ExtHeaderHandler(var P: TestPage "WR4 ExtHeader")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ExtTriggerHandler(var P: TestPage "WR4 ExtTrigger")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderRecExprHandler(var P: TestPage "WR4 HeaderRecExpr")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderRecFieldHandler(var P: TestPage "WR4 HeaderRecField")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowRecFieldHandler(var P: TestPage "WR4 RowRecField")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowRecProcHandler(var P: TestPage "WR4 RowRecProc")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowClearAllHandler(var P: TestPage "WR4 RowClearAll")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure RowEditableHandler(var P: TestPage "WR4 RowEditable")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + Format(P.HV.Editable()));
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'p':
                    P.Previous();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + Format(P.HV.Editable()));
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListArgHandler(var P: TestPage "WR4 HeaderListArg")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListCopyHandler(var P: TestPage "WR4 HeaderListCopy")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderCuArgHandler(var P: TestPage "WR4 HeaderCuArg")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.Tag.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.Tag.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderCuCopyHandler(var P: TestPage "WR4 HeaderCuCopy")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.Tag.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.Tag.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderCuInterfaceHandler(var P: TestPage "WR4 HeaderCuInterface")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.Tag.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.Tag.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListReturnHandler(var P: TestPage "WR4 HeaderListReturn")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListForeachHandler(var P: TestPage "WR4 HeaderListForeach")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListChoiceHandler(var P: TestPage "WR4 HeaderListChoice")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListAliasHandler(var P: TestPage "WR4 HeaderListAlias")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HeaderListExtHandler(var P: TestPage "WR4 HeaderListExt")
    var
        Reads: Text;
        I: Integer;
    begin
        Note('open=', P.Tag.Value() + '/' + P.HV.Value());
        for I := 1 to StrLen(Steps) do begin
            case Steps[I] of
                'n':
                    P.Next();
                'x':
                    P.OtherFld.SetValue('Y');
                'f':
                    P.OrderNoFld.SetValue('F');
            end;
            Reads := Log.Take();
            Note('|' + Format(Steps[I]) + '=' + Reads, P.Tag.Value() + '/' + P.HV.Value());
        end;
        P.OK().Invoke();
    end;
}

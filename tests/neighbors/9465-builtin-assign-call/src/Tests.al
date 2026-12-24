// The shapes next to the assignment forms that corpus:"Probe Property Assign Forms" (AssignCall_*, Y29_*) and
// corpus:"REC GetFewer Key Values"/Get_AssignmentForm_OneValueOfTwo measure.

// The measured form with another variable or value: runs as the call.
codeunit 50110 "NB AC Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalRow: Record "NB AC Row";
        Assert: Codeunit "NB AC Assert";

    [Test]
    procedure Get_GlobalRecord_FieldValue()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Id := 2;
        GlobalRow.Get := Row.Id;
        Assert.Same('row2', GlobalRow.Txt);
    end;

    [Test]
    procedure Get_TemporaryRecord()
    var
        Temp: Record "NB AC Row" temporary;
    begin
        Temp.Id := 5;
        Temp.Txt := 'temp';
        Temp.Insert();
        Clear(Temp);
        Temp.Get := 5;
        Assert.Same('temp', Temp.Txt);
    end;

    [Test]
    procedure Get_MissingRow_AssertError()
    var
        Row: Record "NB AC Row";
        Assigned: Text;
    begin
        Seed();
        asserterror Row.Get := 9;
        Assigned := GetLastErrorText();
        ClearLastError();
        asserterror Row.Get(9);
        Assert.Same(GetLastErrorText(), Assigned);
    end;

    [Test]
    procedure Get_InBranchesAndLoop()
    var
        Row: Record "NB AC Row";
        I: Integer;
        Seen: Text;
    begin
        Seed();
        if Seen = '' then
            Row.Get := 1
        else
            Row.Get := 2;
        Seen += Row.Txt;
        case Row.Id of
            1:
                Row.Get := 3;
        end;
        Seen += Row.Txt;
        for I := 1 to 2 do begin
            Row.Get := I;
            Seen += Row.Txt;
        end;
        Assert.Same('row1row3row1row2', Seen);
    end;

    [Test]
    procedure Get_TextOnIntegerKey()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Get := '2';
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure Get_ParenthesizedValue()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Get := (2);
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure FindSet_BooleanExpression()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.SetFilter(Id, '>1');
        Row.FindSet := 1 = 2;
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure Split_TextVariable()
    var
        Txt: Text;
        Separator: Text;
    begin
        Txt := 'a,b';
        Separator := ',';
        Txt.Split := Separator;
        Assert.Same('a,b', Txt);
    end;

    [Test]
    procedure FieldError_TextVariable()
    var
        RR: RecordRef;
        FR: FieldRef;
        Why: Text;
    begin
        RR.Open(Database::"NB AC Row");
        FR := RR.Field(2);
        Why := 'is wrong';
        asserterror FR.FieldError := Why;
        Assert.Same('Txt is wrong in NB AC Row Id=''0''.', GetLastErrorText());
    end;

    [Test]
    procedure FieldError_Literal_ExcludeCustomerContent()
    var
        RR: RecordRef;
        FR: FieldRef;
        Assigned: Text;
    begin
        RR.Open(Database::"NB AC Row");
        FR := RR.Field(2);
        asserterror FR.FieldError := 'is wrong';
        Assigned := GetLastErrorText(true);
        ClearLastError();
        asserterror FR.FieldError('is wrong');
        Assert.Same(GetLastErrorText(true), Assigned);
    end;

    [Test]
    procedure Bind_Twice_Raises()
    var
        Sub: Codeunit "NB AC Subscriber";
        Assigned: Text;
    begin
        BindSubscription(Sub);
        asserterror BindSubscription := Sub;
        Assigned := GetLastErrorText();
        ClearLastError();
        asserterror BindSubscription(Sub);
        Assert.Same(GetLastErrorText(), Assigned);
    end;

    [Test]
    procedure TextBuilderLength_LongerThanTheText()
    var
        Assigned: TextBuilder;
        Called: TextBuilder;
    begin
        Assigned.Append('ab');
        Called.Append('ab');
        Assigned.Length := 4;
        Called.Length(4);
        Assert.Same(Called.ToText(), Assigned.ToText());
        Assert.Same('4', Format(Assigned.Length()));
    end;

    [Test]
    procedure GetRoot_NodesRemoved()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('r'));
        Doc.RemoveNodes();
        asserterror Doc.GetRoot := Root;
        Assert.Same('The XML node is not set.', GetLastErrorText());
    end;

    [Test]
    procedure GetRoot_RootRemoved()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom('<r/>', Doc);
        Doc.GetRoot(Root);
        Root.Remove();
        asserterror Doc.GetRoot := Root;
        Assert.Same('The XML node is not set.', GetLastErrorText());
    end;

    [Test]
    procedure GetRoot_DocumentWithOnlyAComment()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlComment.Create('c'));
        asserterror Doc.GetRoot := Root;
        Assert.Same('The XML node is not set.', GetLastErrorText());
    end;

    [Test]
    procedure GetRoot_DocumentWithOnlyADeclaration()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        Doc := XmlDocument.Create();
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', 'yes'));
        asserterror Doc.GetRoot(Root);
        Assert.Same('The XML node is not set.', GetLastErrorText());
    end;

    [Test]
    procedure RecGet_PageAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(3);
        Card.RecGet.Invoke();
        Assert.Same('row2', Card.Txt.Value());
    end;

    [Test]
    procedure RecFindSet_PageAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(3);
        Card.RecFindSet.Invoke();
        Assert.Same('row1', Card.Txt.Value());
    end;

    [Test]
    procedure XRecGet_PageAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(3);
        Card.XRecGet.Invoke();
        Assert.Same('row2', Card.Seen.Value());
    end;

    [Test]
    procedure RunRec_PageAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(3);
        Card.RunRec.Invoke();
        Assert.Same('ran 3', Card.Seen.Value());
    end;

    [Test]
    procedure RecGet_TableProcedure()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.GetOwn(2);
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure RecFindSet_TableProcedure()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.FindSetOwn();
        Assert.Same('row1', Row.Txt);
    end;

    [Test]
    procedure RecGet_OnRun()
    var
        Row: Record "NB AC Row";
        Runner: Codeunit "NB AC Own Get Runner";
    begin
        Seed();
        Row.Get(3);
        Runner.Run(Row);
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure XRecGet_TableTrigger()
    var
        Row: Record "NB AC XRec Row";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Insert();
        end;
        Row.Modify(true);
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure Unbind_NotBound_IsNoError()
    var
        Sub: Codeunit "NB AC Subscriber";
    begin
        Session.UnbindSubscription := Sub;
        UnbindSubscription := Sub;
    end;

    [Test]
    procedure Update_InControlTrigger()
    var
        Card: TestPage "NB AC Card";
        Row: Record "NB AC Row";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Txt.SetValue('typed');
        Row.Get(1);
        Assert.Same('typed', Row.Txt);
    end;

    [Test]
    procedure Update_CurrPageInPageExtension()
    var
        Card: TestPage "NB AC Card";
        Row: Record "NB AC Row";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.ExtCurrPageUpdate.Invoke();
        Row.Get(1);
        Assert.Same('ext', Row.Txt);
    end;

    local procedure Seed()
    var
        Row: Record "NB AC Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Insert();
        end;
    end;
}

// The call beside a served form, for the same answer.
codeunit 50112 "NB AC Call Forms"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "NB AC Assert";

    [Test]
    procedure Get_TextOnIntegerKey_CallForm()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Get('2');
        Assert.Same('row2', Row.Txt);
    end;

    [Test]
    procedure GetRoot_EmptyDocument_CallForm()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        Doc := XmlDocument.Create();
        asserterror Doc.GetRoot(Root);
        Assert.Same('The XML node is not set.', GetLastErrorText());
    end;

    local procedure Seed()
    var
        Row: Record "NB AC Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Insert();
        end;
    end;
}

// Forms nothing measures: main's result stays.
codeunit 50113 "NB AC Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalRow: Record "NB AC Row";
        Assert: Codeunit "NB AC Assert";

    [Test]
    procedure FieldError_Variable_ExcludeCustomerContent()
    var
        RR: RecordRef;
        FR: FieldRef;
        Why: Text;
    begin
        RR.Open(Database::"NB AC Row");
        FR := RR.Field(2);
        Why := 'is wrong';
        asserterror FR.FieldError := Why;
        Assert.Same('x', GetLastErrorText(true));
    end;

    [Test]
    procedure FieldError_Variable_ExcludeCustomerContent_CallForm()
    var
        RR: RecordRef;
        FR: FieldRef;
        Why: Text;
    begin
        RR.Open(Database::"NB AC Row");
        FR := RR.Field(2);
        Why := 'is wrong';
        asserterror FR.FieldError(Why);
        Assert.Same('x', GetLastErrorText(true));
    end;

    [Test]
    procedure RecGet_PageExtensionAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.ExtRecGet.Invoke();
    end;

    [Test]
    procedure XRecFindSet_PageAction()
    var
        Card: TestPage "NB AC Own Rec Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.XRecFindSet.Invoke();
    end;

    [Test]
    procedure Get_ReportDataItem()
    begin
        Seed();
        Report.Run(Report::"NB AC Data Item");
    end;

    [Test]
    procedure Split_XmlPortElement()
    var
        Row: Record "NB AC Blob Row";
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"NB AC Element", Out);
    end;

    [Test]
    procedure RunRec_TableProcedure()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Get(1);
        Row.RunOwn();
    end;

    [Test]
    procedure Run_RecordOfAnotherTable()
    var
        Row: Record "NB AC Own Get Row";
        Runner: Codeunit "NB AC Runner";
    begin
        Runner.Run := Row;
    end;

    [Test]
    procedure Get_RecordId()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Get(2);
        GlobalRow.Get := Row.RecordId();
    end;

    [Test]
    procedure Get_Guid()
    var
        Row: Record "NB AC Guid Row";
        G: Guid;
    begin
        G := CreateGuid();
        Row.Id := G;
        Row.Insert();
        Row.Get := G;
    end;

    [Test]
    procedure Get_Variant()
    var
        Row: Record "NB AC Row";
        V: Variant;
    begin
        Seed();
        V := 2;
        Row.Get := V;
    end;

    [Test]
    procedure Get_ArrayElement()
    var
        Rows: array[2] of Record "NB AC Row";
    begin
        Seed();
        Rows[1].Get := 2;
    end;

    [Test]
    procedure FindSet_BareInTable()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.BareFindSet();
    end;

    [Test]
    procedure FindSet_Variant()
    var
        Row: Record "NB AC Row";
        V: Variant;
    begin
        Seed();
        V := true;
        Row.FindSet := V;
    end;

    [Test]
    procedure FindSet_RecordRef()
    var
        RR: RecordRef;
    begin
        Seed();
        RR.Open(Database::"NB AC Row");
        RR.FindSet := true;
    end;

    [Test]
    procedure FindSet_OwnProcedureOfThatName()
    var
        Row: Record "NB AC Own Get Row";
    begin
        Row.FindSet := true;
    end;

    [Test]
    procedure Insert_Boolean()
    var
        Row: Record "NB AC Row";
    begin
        Seed();
        Row.Id := 9;
        Row.Insert := true;
    end;

    [Test]
    procedure FieldError_Label()
    var
        RR: RecordRef;
        FR: FieldRef;
        Why: Label 'is wrong';
    begin
        RR.Open(Database::"NB AC Row");
        FR := RR.Field(2);
        asserterror FR.FieldError := Why;
    end;

    [Test]
    procedure Split_ListOfChar()
    var
        Txt: Text;
        Separators: List of [Char];
    begin
        Txt := 'a,b';
        Separators.Add(',');
        Txt.Split := Separators;
    end;

    [Test]
    procedure Run_This()
    var
        Row: Record "NB AC Row";
        Runner: Codeunit "NB AC Bare Runner";
    begin
        Runner.RunThis(Row);
    end;

    [Test]
    procedure Run_Bare()
    var
        Row: Record "NB AC Row";
        Runner: Codeunit "NB AC Bare Runner";
    begin
        Runner.RunBare(Row);
    end;

    [Test]
    procedure Run_ArrayElement()
    var
        Rows: array[2] of Record "NB AC Row";
        Runner: Codeunit "NB AC Runner";
    begin
        Runner.Run := Rows[1];
    end;

    [Test]
    procedure Bind_This()
    var
        Sub: Codeunit "NB AC Subscriber";
    begin
        Sub.BindThis();
    end;

    [Test]
    procedure Update_PartPage()
    var
        Card: TestPage "NB AC Part Host";
    begin
        Seed();
        Card.OpenEdit();
        Card.UpdatePart.Invoke();
    end;

    [Test]
    procedure Update_Variant()
    var
        Card: TestPage "NB AC Variant Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.UpdateVariant.Invoke();
    end;

    [Test]
    procedure Update_BareInPageExtension()
    var
        Card: TestPage "NB AC Bare Ext Base";
    begin
        Seed();
        Card.OpenEdit();
        Card.ExtBareUpdate.Invoke();
    end;

    [Test]
    procedure Run_ParenthesizedRecord()
    var
        Row: Record "NB AC Row";
        Runner: Codeunit "NB AC Runner";
    begin
        Runner.Run := (Row);
    end;

    [Test]
    procedure Update_OwnProcedureOfThatName()
    var
        Card: TestPage "NB AC Own Update";
    begin
        Seed();
        Card.OpenEdit();
        Card.OwnUpdate.Invoke();
        Assert.Same('own update', Card.Txt.Value());
    end;

    local procedure Seed()
    var
        Row: Record "NB AC Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Insert();
        end;
    end;
}

codeunit 50111 "NB AC Assert"
{
    procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}

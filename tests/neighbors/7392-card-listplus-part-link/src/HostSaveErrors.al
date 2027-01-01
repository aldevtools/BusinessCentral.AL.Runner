// What the test typed into the host is saved at a call on a part or at Close, and the save raises an error. The typed note names
// the error. Error(...) before any write is measured; for every other error main's answer stays on the Document.
page 78740 "NFL Save Document"
{
    PageType = Document;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Note; Rec.Note) { }
            part(Lines; "NFL Part") { SubPageLink = "Head Code" = field("Code"); }
            part(Quiet; "NFL Action Part") { SubPageLink = "Head Code" = field("Code"); }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Raiser: Codeunit "NFL Save Raiser";
    begin
        exit(Raiser.Raise(Rec));
    end;
}

page 78741 "NFL Save Card"
{
    PageType = Card;
    SourceTable = "NFL Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Note; Rec.Note) { }
            part(Lines; "NFL Part") { SubPageLink = "Head Code" = field("Code"); }
            part(Quiet; "NFL Action Part") { SubPageLink = "Head Code" = field("Code"); }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Raiser: Codeunit "NFL Save Raiser";
    begin
        exit(Raiser.Raise(Rec));
    end;
}

page 78742 "NFL Action Part"
{
    PageType = ListPart;
    SourceTable = "NFL Quiet Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Descr; Rec.Descr) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Mark)
            {
                trigger OnAction()
                var
                    Log: Codeunit "NFL Log";
                begin
                    Log.Add('ACTION');
                end;
            }
        }
    }
}

codeunit 78743 "NFL Save Raiser"
{
    procedure Raise(var Head: Record "NFL Head"): Boolean
    var
        Other: Record "NFL Head";
        Log: Codeunit "NFL Log";
    begin
        Log.Add('MODIFY');
        case Head.Note of
            'error':
                Error('The save is refused.');
            'testfield':
                Head.TestField(Note, '');
            'fielderror':
                Head.FieldError(Note);
            'get':
                Other.Get('NONE');
            'write':
                begin
                    Other."Code" := 'H9';
                    Other.Insert();
                    Error('The save is refused after a write.');
                end;
            'veto':
                exit(false);
        end;
        exit(true);
    end;
}

codeunit 78744 "NFL Host Save Errors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NFL Log";

    [Test]
    procedure DocumentErrorAtCallOnPart()
    begin
        DocumentTypedCallClose('error', 'MODIFY No / stored ');
    end;

    [Test]
    procedure DocumentTestFieldAtCallOnPart()
    begin
        DocumentCloseRaises('testfield', true);
    end;

    [Test]
    procedure DocumentFieldErrorAtCallOnPart()
    begin
        DocumentCloseRaises('fielderror', true);
    end;

    [Test]
    procedure DocumentGetErrorAtCallOnPart()
    begin
        DocumentCloseRaises('get', true);
    end;

    [Test]
    procedure DocumentErrorAfterWriteAtCallOnPart()
    begin
        DocumentCloseRaises('write', true);
    end;

    [Test]
    procedure DocumentTestFieldAtCallOnOtherPart()
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('testfield');
        Log.Take();
        P.Quiet.Last();
        Assert(Log.Take(), 'MODIFY ');
    end;

    [Test]
    procedure DocumentErrorAtClose()
    begin
        DocumentTypedClose('error', 'MODIFY / stored ');
    end;

    [Test]
    procedure DocumentTestFieldAtClose()
    begin
        DocumentCloseRaises('testfield', false);
    end;

    [Test]
    procedure DocumentErrorAfterWriteAtClose()
    begin
        DocumentCloseRaises('write', false);
    end;

    [Test]
    procedure CardErrorAtClose()
    var
        P: TestPage "NFL Save Card";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('error');
        Log.Take();
        P.Close();
        Assert(Log.Take(), 'MODIFY ');
        Assert(Stored(), '');
    end;

    [Test]
    procedure CardTestFieldAtClose()
    var
        P: TestPage "NFL Save Card";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('testfield');
        P.Close();
    end;

    [Test]
    procedure CardTestFieldAtCallOnPart()
    var
        P: TestPage "NFL Save Card";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('testfield');
        P.Lines.Last();
    end;

    [Test]
    procedure DocumentVetoAtCallOnPart()
    begin
        DocumentTypedCallClose('veto', 'MODIFY No / stored ');
    end;

    [Test]
    procedure DocumentSecondPartAfterTyping()
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Lines.Last();
        P.Note.SetValue('typed');
        Log.Take();
        P.Quiet.Last();
        Assert(Log.Take() + Stored(), 'MODIFY typed');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure DocumentTypedAgainThenSecondPart()
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('one');
        P.Lines.Last();
        P.Note.SetValue('two');
        Log.Take();
        P.Quiet.Last();
        Assert(Log.Take() + Stored(), 'one');
        P.Close();
        Assert(Log.Take() + Stored(), 'MODIFY two');
    end;

    [Test]
    procedure DocumentActionOfAnotherPart()
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        Log.Take();
        P.Quiet.Mark.Invoke();
        Assert(Log.Take(), 'ACTION ');
        P.Close();
    end;

    [Test]
    procedure CardActionOfAnotherPart()
    var
        P: TestPage "NFL Save Card";
    begin
        Seed();
        P.OpenEdit();
        P.Quiet.Mark.Invoke();
    end;

    [Test]
    procedure DocumentFieldErrorFailedPartThenOtherPart()
    begin
        DocumentTwoParts('fielderror', 'MODIFY ');
    end;

    [Test]
    procedure DocumentErrorAfterWriteFailedPartThenOtherPart()
    begin
        DocumentTwoParts('write', 'MODIFY ');
    end;

    [Test]
    procedure DocumentFieldErrorRunsOnce()
    begin
        DocumentCloseError('fielderror', 'Note must not be fielderror');
    end;

    [Test]
    procedure DocumentErrorAfterWriteRunsOnce()
    begin
        DocumentCloseError('write', 'The save is refused after a write.');
    end;

    [Test]
    procedure DocumentSameValueThenCallOnPart()
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('');
        Log.Take();
        Assert(Format(P.Lines.Last()), 'No');
        P.Close();
        Assert(Log.Take(), '');
    end;

    [Test]
    procedure CardSameValueThenCallOnPart()
    var
        P: TestPage "NFL Save Card";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue('');
        Log.Take();
        Assert(Format(P.Lines.Last()), 'No');
        Assert(P.Lines.Descr.Value(), '');
        P.Close();
        Assert(Log.Take(), '');
    end;

    local procedure DocumentTwoParts(Note: Text; Expected: Text)
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue(Note);
        Log.Take();
        P.Lines.Last();
        P.Quiet.Last();
        P.Close();
        Assert(Log.Take(), Expected);
    end;

    local procedure DocumentCloseError(Note: Text; Expected: Text)
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue(Note);
        Log.Take();
        P.Lines.Last();
        asserterror P.Close();
        if StrPos(GetLastErrorText(), Expected) <> 1 then
            Error('Got <%1>.', GetLastErrorText());
        Assert(Log.Take(), 'MODIFY ');
    end;

    local procedure DocumentTypedCallClose(Note: Text; Expected: Text)
    var
        P: TestPage "NFL Save Document";
        Answer: Text;
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue(Note);
        Log.Take();
        Answer := Format(P.Lines.Last());
        Answer := Log.Take() + Answer;
        P.Close();
        Assert(Answer + ' ' + Log.Take() + '/ stored ' + Stored(), Expected);
    end;

    local procedure DocumentCloseRaises(Note: Text; CallPart: Boolean)
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue(Note);
        if CallPart then
            Assert(Format(P.Lines.Last()), 'No');
        asserterror P.Close();
        Assert(Stored(), '');
    end;

    local procedure DocumentTypedClose(Note: Text; Expected: Text)
    var
        P: TestPage "NFL Save Document";
    begin
        Seed();
        P.OpenEdit();
        P.Note.SetValue(Note);
        Log.Take();
        P.Close();
        Assert(Log.Take() + '/ stored ' + Stored(), Expected);
    end;

    local procedure Stored(): Text
    var
        Head: Record "NFL Head";
    begin
        Head.Get('H1');
        exit(Head.Note);
    end;

    local procedure Seed()
    var
        Head: Record "NFL Head";
    begin
        Head.DeleteAll();
        Head."Code" := 'H1';
        Head.Insert();
        // An asserterror rolls back to here.
        Commit();
        Log.Reset('error');
    end;

    local procedure Assert(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>.', Expected, Actual);
    end;
}

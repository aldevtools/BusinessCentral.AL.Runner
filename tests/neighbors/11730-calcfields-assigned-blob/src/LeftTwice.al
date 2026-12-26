// Streams opened on a Blob field whose record then changes its buffer twice (al-runner issue 11730). Every expected value is what
// BC 28.5 gave.
codeunit 50131 "NCB Left Twice Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: List of [Text];
        Expected: List of [Text];

    [Test]
    procedure StreamLeftTwice_CalcFieldsTwice_EmptyBlob()
    // CalcFields twice, a stream opened before each, then a write.
    begin
        Initialize();
        TwiceEmptied('');
        Expect('first stream=');
        Expect('second stream=');
        Expect('value=late');
        Check();
    end;

    [Test]
    procedure StreamLeftTwice_CalcFieldsTwice_WrittenBlob()
    // The same, and the Blob held a value before.
    begin
        Initialize();
        TwiceEmptied('new');
        Expect('first stream=new');
        Expect('second stream=');
        Expect('value=late');
        Check();
    end;

    [Test]
    procedure StreamLeftTwice_CalcFields_ThenAssigned_EmptyBlob()
    // CalcFields, then the value of another record, a stream opened before each.
    begin
        Initialize();
        EmptiedThenAssigned('');
        Expect('first stream=');
        Expect('second stream=late');
        Expect('value=late');
        Check();
    end;

    [Test]
    procedure StreamLeftTwice_CalcFields_ThenAssigned_WrittenBlob()
    // The same, and the Blob held a value before.
    begin
        Initialize();
        EmptiedThenAssigned('new');
        Expect('first stream=new');
        Expect('second stream=late');
        Expect('value=late');
        Check();
    end;

    [Test]
    procedure StreamLeftTwice_KeyChanged_ThenAssigned_Temporary()
    // A temporary record leaves its row by another key, then gets the value of another record.
    begin
        Initialize();
        PartedThenAssigned();
        Expect('first stream=new');
        Expect('second stream=late');
        Expect('value=late');
        Check();
    end;

    // The record is not stored: CalcFields empties its Blob.
    local procedure TwiceEmptied(Before: Text)
    var
        Row: Record "NCB Writer Row";
        First: InStream;
        Second: InStream;
    begin
        if Before <> '' then
            WriteInto(Row, Before);
        Row.Data.CreateInStream(First);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(Second);
        Row.CalcFields(Data);
        WriteInto(Row, 'late');
        ReadBoth(First, Second);
        Observe('value', ValueOf(Row));
    end;

    local procedure EmptiedThenAssigned(Before: Text)
    var
        Row: Record "NCB Writer Row";
        Other: Record "NCB Writer Row";
        First: InStream;
        Second: InStream;
    begin
        if Before <> '' then
            WriteInto(Row, Before);
        WriteInto(Other, 'late');
        Row.Data.CreateInStream(First);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(Second);
        Row.Data := Other.Data;
        ReadBoth(First, Second);
        Observe('value', ValueOf(Row));
    end;

    local procedure PartedThenAssigned()
    var
        Row: Record "NCB Writer Row" temporary;
        Other: Record "NCB Writer Row";
        First: InStream;
        Second: InStream;
    begin
        Row."Code" := 'A';
        Row.Insert();
        WriteInto(Other, 'new');
        Row.Data := Other.Data;
        Row.Data.CreateInStream(First);
        Row."Code" := 'B';
        Row."Code" := 'A';
        Row.Data.CreateInStream(Second);
        WriteInto(Other, 'late');
        Row.Data := Other.Data;
        ReadBoth(First, Second);
        Observe('value', ValueOf(Row));
    end;

    local procedure ReadBoth(First: InStream; Second: InStream)
    var
        Part: Text;
    begin
        First.ReadText(Part);
        Observe('first stream', Part);
        Clear(Part);
        Second.ReadText(Part);
        Observe('second stream', Part);
    end;

    local procedure Initialize()
    var
        Row: Record "NCB Writer Row";
    begin
        Clear(Seen);
        Clear(Expected);
        Row.DeleteAll();
    end;

    local procedure WriteInto(var Row: Record "NCB Writer Row"; Value: Text)
    var
        OS: OutStream;
    begin
        Row.Data.CreateOutStream(OS);
        OS.WriteText(Value);
    end;

    local procedure ValueOf(var Row: Record "NCB Writer Row"): Text
    var
        IS: InStream;
        Value: Text;
    begin
        if not Row.Data.HasValue() then
            exit('-');
        Row.Data.CreateInStream(IS);
        IS.ReadText(Value);
        exit(Value);
    end;

    local procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Add(Name + '=' + Value);
    end;

    local procedure Expect(Line: Text)
    begin
        Expected.Add(Line);
    end;

    local procedure Check()
    var
        All: Text;
        Line: Text;
        I: Integer;
        Same: Boolean;
    begin
        Same := Seen.Count() = Expected.Count();
        for I := 1 to Seen.Count() do begin
            Seen.Get(I, Line);
            All += Line + ';';
            if Same then
                Same := Line = Expected.Get(I);
        end;
        if not Same then
            Error('SEEN[%1]SEEN', All);
    end;
}

// Each test ends in an error that carries what it saw, so a difference between the two binaries shows in the message.
codeunit 50101 "NB Init Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Init Log";

    local procedure Show()
    begin
        Error('seen %1', Log.Get());
    end;

    local procedure Arg(): Text
    begin
        Log.Add('arg');
        exit('a');
    end;

    local procedure TakeByValue(Port: XmlPort "NB Init Port")
    begin
        Log.Add('byvalue');
    end;

    local procedure TakeByVar(var Port: XmlPort "NB Init Port")
    begin
        Log.Add('byvar');
    end;

    local procedure ExitPort(): XmlPort "NB Init Port"
    var
        Port: XmlPort "NB Init Port";
    begin
        exit(Port);
    end;

    local procedure ExportTo(var Port: XmlPort "NB Init Port"): Boolean
    var
        Blob: Codeunit "Temp Blob Neighbor";
        OutStr: OutStream;
    begin
        Blob.OutStream(OutStr);
        Port.SetDestination(OutStr);
        exit(Port.Export());
    end;

    [Test]
    procedure PortWithoutTrigger()
    var
        Port: XmlPort "NB Plain Port";
    begin
        Log.Arm('');
        Log.Add(Port.Note());
        Show();
    end;

    [Test]
    procedure PassedByValue()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        TakeByValue(Port);
        Show();
    end;

    [Test]
    procedure PassedByVar()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        TakeByVar(Port);
        Show();
    end;

    [Test]
    procedure DeclaredOnly()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Show();
    end;

    [Test]
    procedure ProcedureWithArgument()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Port.Note(Arg());
        Show();
    end;

    [Test]
    procedure SelfUseInPort()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Port.SelfUse();
        Show();
    end;

    [Test]
    procedure PropertyRead()
    var
        Port: XmlPort "NB Init Port";
        Encoding: TextEncoding;
    begin
        Log.Arm('');
        Encoding := Port.TextEncoding();
        Log.Add('after');
        Show();
    end;

    [Test]
    procedure Assigned()
    var
        Port: XmlPort "NB Init Port";
        Other: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Other := Port;
        Log.Add('after');
        Show();
    end;

    [Test]
    procedure ExitValue()
    begin
        Log.Arm('');
        ExitPort();
        Log.Add('after');
        Show();
    end;

    [Test]
    procedure ArrayElements()
    var
        Port: array[2] of XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Port[2].Note('two');
        Port[1].Note('one');
        Port[2].Note('again');
        Show();
    end;

    [Test]
    procedure ClearStartsOver()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('');
        Port.Note('one');
        Clear(Port);
        Port.Note('two');
        Show();
    end;

    [Test]
    procedure IntoVariant()
    var
        Port: XmlPort "NB Init Port";
        Holder: Variant;
    begin
        Log.Arm('');
        Holder := Port;
        Log.Add('after');
        Show();
    end;

    [Test]
    procedure ErrorThenNextUse()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('error');
        asserterror Port.Note('one');
        Log.Add(GetLastErrorText());
        Port.Note('two');
        Show();
    end;

    [Test]
    procedure QuitThenExportTwice()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('quit');
        Log.Add(Format(ExportTo(Port), 0, 9));
        Log.Add(Format(ExportTo(Port), 0, 9));
        Show();
    end;

    [Test]
    procedure QuitThenWrongDirection()
    var
        Port: XmlPort "NB Export Only Port";
    begin
        Log.Arm('');
        Log.Add(Format(Port.Import(), 0, 9));
        Show();
    end;

    [Test]
    procedure StaticExportResultUsedError()
    var
        Blob: Codeunit "Temp Blob Neighbor";
        OutStr: OutStream;
        Ok: Boolean;
    begin
        Log.Arm('error');
        Blob.OutStream(OutStr);
        Ok := Xmlport.Export(Xmlport::"NB Init Port", OutStr);
        Log.Add(Format(Ok, 0, 9) + ' ' + GetLastErrorText());
        Show();
    end;

    [Test]
    procedure StaticExportStatementError()
    var
        Blob: Codeunit "Temp Blob Neighbor";
        OutStr: OutStream;
    begin
        Log.Arm('error');
        Blob.OutStream(OutStr);
        Xmlport.Export(Xmlport::"NB Init Port", OutStr);
        Show();
    end;

    [Test]
    procedure TryFunctionOfPort()
    var
        Port: XmlPort "NB Init Port";
    begin
        Log.Arm('error');
        if not TryNote(Port) then
            Log.Add('false ' + GetLastErrorText());
        Show();
    end;

    [TryFunction]
    local procedure TryNote(var Port: XmlPort "NB Init Port")
    begin
        Port.Note(Arg());
    end;
}

codeunit 50102 "Temp Blob Neighbor"
{
    var
        Holder: Record "NB Blob" temporary;

    procedure OutStream(var OutStr: OutStream)
    begin
        Holder.Content.CreateOutStream(OutStr);
    end;
}

table 50101 "NB Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

codeunit 50100 "NB FAR Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_SourceHost()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Src Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_HostUpdate()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetHostUpdate.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostQtyFilter()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Qty.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_NoTestFilter()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_CodeFilterBefore()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Lines.OwnFilter.Invoke();
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_OpenViewSourceHost()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Src Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenView();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_LinkedPart()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Linked Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_CardPart()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Card Part Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_DocumentHost()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Document Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure OwnReset()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Lines.OwnReset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure HostReset_ActionError()
    var
        P: TestPage "NB FAR Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        asserterror P.ResetThenError.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostQty_NoTestFilter()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.QtyOnly.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_RecMoved()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetLast.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_NoMatch()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R9');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_OpenViewNoSource()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenView();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_PartUpdate()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetPartUpdate.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_SourcePartUpdate()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Src Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetPartUpdate.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        Seen += Message + '|';
    end;

    var
        Seen: Text;
}

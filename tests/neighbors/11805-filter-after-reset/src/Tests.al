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

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_Find()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Find Host";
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
    procedure HostReset_Next()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Next Host";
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
    procedure HostReset_Agr()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Agr Host";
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
    procedure HostReset_Agcr()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Agcr Host";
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
    procedure HostReset_Two()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Two Host";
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
    procedure HostReset_Hidden()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Hidden Host";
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
    procedure HostReset_SubView()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR SubView Host";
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
    procedure HostReset_SrcView()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR SrcView Host";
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
    procedure HostReset_Sorted()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Sorted Host";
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
    procedure HostReset_Sub()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Sub Host";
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
    procedure HostReset_Save()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Save Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetSave.Invoke();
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
    procedure HostReset_Descending()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Key Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ResetDesc.Invoke();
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
    procedure HostNothing()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Retype Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Nothing.Invoke();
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
    procedure HostReset_CodeReplaced()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Retype Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Lines.OwnCode.Invoke();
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
    procedure HostReset_Switched()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenEdit();
        P.View().Invoke();
        P.Edit().Invoke();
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
    [HandlerFunctions('RetypeHandler')]
    procedure HostReset_TestRetyped()
    begin
        Seen := '';
        Retype.OpenEdit();
        Retype.Lines.Filter.SetFilter("Code", 'R2');
        Retype.ResetAsk.Invoke();
        if Retype.Lines.First() then
            repeat
                Seen += ' ' + Retype.Lines.C.Value();
            until not Retype.Lines.Next();
        if Seen <> ' R3' then
            Error('seen %1', Seen);
    end;

    [MessageHandler]
    procedure RetypeHandler(Message: Text[1024])
    begin
        Retype.Lines.Filter.SetFilter("Code", 'R3');
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure HostReset_ByKey()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR ByKey Host";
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
    procedure HostReset_Marked()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Marked Host";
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
    procedure HostReset_Grouped()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Grouped Host";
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
    procedure HostReset_OpenViewStored()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Stored Host";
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
    procedure HostReset_OpenEditStored()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Stored Host";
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
    procedure HostReset_OpenNew()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        Seen := '';
        P.OpenNew();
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
    procedure HostReset_ExtTrigger()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Ext Host";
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
    procedure HostReset_FieldDesc()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR FieldDesc Host";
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
    procedure HostReset_MarkedRow()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR MarkedRow Host";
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
    procedure Host_SetView()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoSetView.Invoke();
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
    procedure Host_SetRecFilter()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoSetRecFilter.Invoke();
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
    procedure Host_CopyFilters()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoCopyFilters.Invoke();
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
    procedure Host_SetFilter()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoSetFilter.Invoke();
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
    // the refill adds a key, which may be a rename: the part keeps what the action leaves
    procedure Host_Refill()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoRefill.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ';| R9 ' then
            Error('seen [%1]', Seen);
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure Host_ExtensionAction()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.ExtReset.Invoke();
        P.Peek.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> 'R2;| R2 R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_RecMovedThenNext()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoSetRecFilter.Invoke();
        Seen := Format(P.Lines.Next(), 0, 9) + ' ' + P.Lines.C.Value();
        if Seen <> 'true R3' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_RecMovedThenPrevious()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoSetRecFilter.Invoke();
        Seen := Format(P.Lines.Previous(), 0, 9) + ' ' + P.Lines.C.Value();
        if Seen <> 'true R1' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_RecMovedThenValue()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoSetRecFilter.Invoke();
        Seen := P.Lines.C.Value();
        if Seen <> 'R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_FirstRowDeleted()
    var
        P: TestPage "NB FAR Methods Host";
        Shown: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter(Qty, '1..2');
        P.Lines.First();
        P.DoDeleteFirst.Invoke();
        if P.Lines.First() then
            repeat
                Shown += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Shown <> ' R2 R3' then
            Error('seen %1', Shown);
    end;

    [Test]
    procedure Host_RowLeftFilter()
    var
        P: TestPage "NB FAR Methods Host";
        Shown: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter(Qty, '1..2');
        P.Lines.First();
        P.Lines.Next();
        P.DoQtyOut.Invoke();
        if P.Lines.First() then
            repeat
                Shown += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Shown <> ' R1 R2 R3' then
            Error('seen %1', Shown);
    end;

    [Test]
    procedure Host_SecondRowDeleted()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoDeleteSecond.Invoke();
        if P.Lines.C.Value() <> 'R1' then
            Error('seen %1', P.Lines.C.Value());
    end;

    [Test]
    procedure Host_StoredRecMoved()
    var
        Head: Record "NB FAR Head";
        P: TestPage "NB FAR Stored Host";
    begin
        Head.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.ResetLast.Invoke();
        if P.Lines.C.Value() <> 'R2' then
            Error('seen %1', P.Lines.C.Value());
    end;

    // no cell for a rename: the part keeps what the action leaves
    [Test]
    procedure Host_SecondRowRenamed()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoRenameSecond.Invoke();
        if P.Lines.C.Value() <> 'R25' then
            Error('seen %1', P.Lines.C.Value());
    end;

    [Test]
    procedure Host_TwoActions_GetThenReset()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoGetOnly.Invoke();
        P.Reset.Invoke();
        Seen := P.Lines.C.Value();
        if Seen <> 'R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_OnLine_SetRecFilter_Previous()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R2');
        P.Lines.First();
        while P.Lines.Next() do;
        P.DoSetRecFilter.Invoke();
        Seen := Format(P.Lines.Previous(), 0, 9) + ' ' + P.Lines.C.Value();
        if Seen <> 'true R2' then
            Error('seen %1', Seen);
    end;

    [Test]
    procedure Host_BufferAssign_Qty()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoAssign.Invoke();
        Seen := P.Lines.Qty.Value();
        if Seen <> '2' then
            Error('seen %1', Seen);
    end;

    // no cell for an action that replaces no filter: the part keeps what it leaves
    [Test]
    procedure Host_GetOnly()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoGetOnly.Invoke();
        if P.Lines.C.Value() <> 'R3' then
            Error('seen %1', P.Lines.C.Value());
    end;

    // no cell for an action started with Rec outside the filters: the part keeps what it leaves
    [Test]
    procedure Host_ResetAfterRowLeftFilter()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter(Qty, '1..2');
        P.Lines.First();
        P.Lines.Next();
        P.DoQtyOut.Invoke();
        P.Reset.Invoke();
        if P.Lines.C.Value() <> 'R2' then
            Error('seen %1', P.Lines.C.Value());
    end;

    // the test's own move drops the place kept across actions
    [Test]
    procedure Host_KeptFirst()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoGetFirst.Invoke();
        if P.Lines.First() then;
        P.Reset.Invoke();
        if P.Lines.C.Value() <> 'R1' then
            Error('seen %1', P.Lines.C.Value());
    end;

    // the test's own move drops the place kept across actions
    [Test]
    procedure Host_KeptNewLine()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.DoGetOnly.Invoke();
        while P.Lines.Next() do;
        P.Reset.Invoke();
        if P.Lines.C.Value() <> '' then
            Error('seen %1', P.Lines.C.Value());
    end;

    // the place kept across actions is spent by the restore: a later action does not bring back the deleted row
    [Test]
    procedure Host_ThreeActions()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoGetFirst.Invoke();
        P.DoDeleteSecondAside.Invoke();
        P.DoInsertSecond.Invoke();
        if P.Lines.C.Value() <> 'R1' then
            Error('on %1', P.Lines.C.Value());
    end;

    // no cell for a rename: the part keeps what the action leaves
    [Test]
    procedure Host_RenameNoMatch()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.DoRenameOnly.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 R3 R9 ' then
            Error('seen %1', Seen);
    end;

    // no cell for a rename: the part keeps what the action leaves
    [Test]
    procedure Host_RenameAndDelete()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R2');
        P.Lines.First();
        P.Lines.Next();
        P.DoRenameDelete.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 R25 ' then
            Error('seen [%1]', Seen);
    end;

    // no cell for a delete with an insert: the part keeps what the action leaves
    [Test]
    procedure Host_DeleteAndInsert()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoDeleteInsert.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 R3 R9 ' then
            Error('seen %1', Seen);
    end;

    // no cell deletes more than the client's row: the part keeps what the action leaves
    [Test]
    procedure Host_DeleteTwo()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoDeleteTwo.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 ' then
            Error('seen [%1]', Seen);
    end;

    // a failed action leaves the client where the action before it left it
    [Test]
    procedure Host_FailedActionBetween()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R3');
        P.Lines.First();
        P.Lines.Next();
        P.DoGetFirst.Invoke();
        asserterror P.DoFail.Invoke();
        P.DoResetOnly.Invoke();
        if P.Lines.C.Value() <> 'R2' then
            Error('on %1', P.Lines.C.Value());
    end;

    // a rename onto a key the action freed is no plain delete: the part keeps what the action leaves
    [Test]
    procedure Host_RenameOntoFreed()
    var
        P: TestPage "NB FAR Methods Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R2');
        P.Lines.First();
        P.Lines.Next();
        P.DoRenameFreed.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 R3 ' then
            Error('seen [%1]', Seen);
    end;

    [Test]
    procedure Stored_RenameOntoFreed()
    var
        P: TestPage "NB FAR Stored Host";
        Seen: Text;
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R1..R2');
        P.Lines.First();
        P.Lines.Next();
        P.DoRenameFreed.Invoke();
        if P.Lines.First() then
            repeat
                Seen += ' ' + P.Lines.C.Value();
            until not P.Lines.Next();
        if Seen <> ' R1 R3 ' then
            Error('seen [%1]', Seen);
    end;

    // several rows deleted and none left to match: the filter stays ("LT FSR2 Test"/TempPart_NoMatchLeft deletes them all)
    [Test]
    procedure Host_DeleteTwoNoMatch()
    var
        P: TestPage "NB FAR Methods Host";
    begin
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2|R3');
        P.Lines.First();
        P.DoDeleteTwo.Invoke();
        if P.Lines.First() then
            Error('on %1', P.Lines.C.Value());
    end;

    // holding the part is no AL read: an insert pending on another table stays readable
    [Test]
    procedure Stored_NoOpRowVersion()
    var
        Other: Record "NB FAR Other";
        P: TestPage "NB FAR Stored Host";
    begin
        Other.DeleteAll();
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        Commit();
        Other."Entry No." := 1;
        Other.Insert();
        P.DoNothing.Invoke();
        if Database.LastUsedRowVersion() = 0 then
            Error('zero');
    end;

    [Test]
    procedure Stored_NoOpRowVersionCommitted()
    var
        Other: Record "NB FAR Other";
        P: TestPage "NB FAR Stored Host";
    begin
        Other.DeleteAll();
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        Commit();
        Other."Entry No." := 1;
        Other.Insert();
        Commit();
        P.DoNothing.Invoke();
        if Database.LastUsedRowVersion() = 0 then
            Error('zero');
    end;

    // the row the restore gives Rec is loaded as a read loads it: its Blob is not the stored one
    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure Stored_BlobNotShared()
    var
        P: TestPage "NB FAR Stored Host";
    begin
        Seen := '';
        P.OpenEdit();
        P.Lines.Filter.SetFilter("Code", 'R2');
        P.Reset.Invoke();
        P.PeekNote.Invoke();
        if Seen <> 'note|' then
            Error('seen [%1]', Seen);
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        Seen += Message + '|';
    end;

    var
        Seen: Text;
        Retype: TestPage "NB FAR Retype Host";
}

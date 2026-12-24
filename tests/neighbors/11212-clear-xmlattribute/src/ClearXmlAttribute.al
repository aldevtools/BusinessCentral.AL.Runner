// The shapes next to the one al-runner issue 11212 measures (Clear of an XmlAttribute that holds an attribute): the callers
// (a procedure, a codeunit's OnRun, an event subscriber, a TryFunction), the places the variable lives in, what the other holders keep, the
// readers of the cleared variable, and the Clears that keep main's answer (never assigned, XmlElement, XmlNode, ClearAll, XmlText).

codeunit 78620 "NB Clear Attr Holder"
{
    SingleInstance = true;

    var
        Held: XmlAttribute;

    trigger OnRun()
    begin
        Clear(Held);
    end;

    procedure Hold(A: XmlAttribute)
    begin
        Held := A;
    end;

    procedure Holds(): Boolean
    var
        Txt: Text;
    begin
        exit(TryName(Txt));
    end;

    procedure ClearEverything()
    begin
        ClearAll();
    end;

    [TryFunction]
    local procedure TryName(var Txt: Text)
    begin
        Txt := Held.Name();
    end;
}

codeunit 78621 "NB Clear Attr Events"
{
    [IntegrationEvent(false, false)]
    procedure OnClearAttribute(var A: XmlAttribute)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Clear Attr Events", OnClearAttribute, '', false, false)]
    local procedure ClearIt(var A: XmlAttribute)
    begin
        Clear(A);
    end;
}

codeunit 78622 "NB Clear Attr Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Load(var Owner: XmlElement; var A: XmlAttribute)
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom('<r p="1" x="2"/>', Doc);
        Doc.GetRoot(Owner);
        Owner.Attributes().Get('x', A);
    end;

    [TryFunction]
    local procedure TryShow(A: XmlAttribute; var Txt: Text)
    begin
        Txt := A.Name() + '=' + A.Value();
    end;

    local procedure Show(A: XmlAttribute): Text
    var
        Txt: Text;
    begin
        if TryShow(A, Txt) then
            exit(Txt);
        exit(GetLastErrorCode());
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // ---- what main answers: these stay clean

    [Test]
    procedure Main_NeverAssigned()
    var
        A: XmlAttribute;
    begin
        Clear(A);
        Same('NotInitialized', Show(A));
    end;

    [Test]
    procedure Main_XmlNodeHoldingAnAttribute()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        N: XmlNode;
    begin
        Load(Owner, A);
        N := A.AsXmlNode();
        Clear(N);
        Same('x=2', Show(A));
    end;

    [Test]
    procedure Main_XmlElementOwner()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Clear(Owner);
        Same('x=2', Show(A));
    end;

    [Test]
    procedure Main_ClearAllOfAGlobal()
    var
        Holder: Codeunit "NB Clear Attr Holder";
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Holder.Hold(A);
        Holder.ClearEverything();
        Same('No', Format(Holder.Holds()));
        Same('x=2', Show(A));
    end;

    // ---- served now

    [Test]
    procedure Local_ThenRead()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Clear(A);
        Same('NotInitialized', Show(A));
    end;

    [Test]
    procedure Twice()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Clear(A);
        Clear(A);
        Same('NotInitialized', Show(A));
    end;

    [Test]
    procedure SecondVariableAndElementKeepIt()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        Alias: XmlAttribute;
        Txt: Text;
    begin
        Load(Owner, A);
        Alias := A;
        Clear(A);
        Alias.Value := '9';
        Owner.WriteTo(Txt);
        Same('<r p="1" x="9" />', Txt);
        Same('Yes', Format(Owner.Attributes().Get('x', A)));
        Same('x=9', Show(A));
    end;

    [Test]
    procedure GlobalOfASingleInstanceInOnRun()
    var
        Holder: Codeunit "NB Clear Attr Holder";
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Holder.Hold(A);
        Holder.Run();
        Same('No', Format(Holder.Holds()));
        Same('x=2', Show(A));
    end;

    [Test]
    procedure VarParameterOfASubscriber()
    var
        Events: Codeunit "NB Clear Attr Events";
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Events.OnClearAttribute(A);
        Same('NotInitialized', Show(A));
    end;

    local procedure ClearValue(A: XmlAttribute)
    begin
        Clear(A);
    end;

    [Test]
    procedure ValueParameterKeepsTheCallers()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        ClearValue(A);
        Same('x=2', Show(A));
    end;

    [TryFunction]
    local procedure TryClearAndFail(var A: XmlAttribute)
    begin
        Clear(A);
        Error('stop');
    end;

    [Test]
    procedure VarParameterOfAFailingTryFunction()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Same('No', Format(TryClearAndFail(A)));
        Same('NotInitialized', Show(A));
    end;

    [Test]
    procedure ArrayElementAndArray()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        Items: array[2] of XmlAttribute;
    begin
        Load(Owner, A);
        Items[1] := A;
        Items[2] := A;
        Clear(Items[1]);
        Same('NotInitialized', Show(Items[1]));
        Same('x=2', Show(Items[2]));
        Items[1] := A;
        Clear(Items);
        Same('NotInitialized', Show(Items[1]));
        Same('NotInitialized', Show(Items[2]));
        Same('x=2', Show(A));
    end;

    [Test]
    procedure RemovedAttribute()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        Alias: XmlAttribute;
    begin
        Load(Owner, A);
        A.Remove();
        Alias := A;
        Clear(A);
        Same('NotInitialized', Show(A));
        Same('x=2', Show(Alias));
    end;

    [Test]
    procedure ThenCreate()
    var
        Owner: XmlElement;
        A: XmlAttribute;
    begin
        Load(Owner, A);
        Clear(A);
        A := XmlAttribute.Create('y', '5');
        Same('y=5', Show(A));
    end;

    [Test]
    procedure ThenSelectNodes()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        Load(Owner, A);
        Clear(A);
        asserterror A.SelectNodes('..', L);
        Same('NotInitialized', GetLastErrorCode());
    end;

    // ---- still refused, as on main

    [Test]
    procedure Refused_ThenSelectNodesWithAManager()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        L: XmlNodeList;
        Mgr: XmlNamespaceManager;
    begin
        Load(Owner, A);
        Clear(A);
        asserterror A.SelectNodes('..', Mgr, L);
    end;

    [Test]
    procedure Refused_ThenGetParent()
    var
        Owner: XmlElement;
        A: XmlAttribute;
        Found: Boolean;
    begin
        Load(Owner, A);
        Clear(A);
        asserterror Found := A.GetParent(Owner);
        Same('NotInitialized', GetLastErrorCode());
    end;

    [Test]
    procedure Refused_XmlText()
    var
        T: XmlText;
    begin
        T := XmlText.Create('t');
        Clear(T);
    end;
}

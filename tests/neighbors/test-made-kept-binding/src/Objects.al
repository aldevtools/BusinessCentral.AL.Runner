codeunit 60980 "TMB Publisher"
{
    procedure Raise(): Text
    var
        Hits: Text;
    begin
        OnAsk(Hits);
        exit(Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk(var Hits: Text)
    begin
    end;
}

codeunit 60981 "TMB Subscriber"
{
    EventSubscriberInstance = Manual;

    var
        Tag: Text;

    procedure SetTag(NewTag: Text)
    begin
        Tag := NewTag;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"TMB Publisher", 'OnAsk', '', false, false)]
    local procedure H(var Hits: Text)
    begin
        Hits += Tag + ';';
    end;
}

codeunit 60982 "TMB Inner"
{
    var
        Sub: Codeunit "TMB Subscriber";

    procedure Bind()
    begin
        Sub.SetTag('deep');
        BindSubscription(Sub);
    end;
}

codeunit 60983 "TMB Holder"
{
    SingleInstance = true;

    var
        Direct: Codeunit "TMB Subscriber";
        Cells: array[2] of Codeunit "TMB Subscriber";
        Inner: Codeunit "TMB Inner";

    procedure BindDirect()
    begin
        Direct.SetTag('direct');
        BindSubscription(Direct);
    end;

    procedure BindInArray()
    begin
        Cells[1].SetTag('array');
        BindSubscription(Cells[1]);
    end;

    procedure BindDeeper()
    begin
        Inner.Bind();
    end;
}

codeunit 60984 "TMB Tests A"
{
    Subtype = Test;

    [Test]
    procedure BindsThree()
    var
        Holder: Codeunit "TMB Holder";
        Publisher: Codeunit "TMB Publisher";
        Hits: Text;
    begin
        Holder.BindDirect();
        Holder.BindInArray();
        Holder.BindDeeper();
        Hits := Publisher.Raise();
        if Hits <> 'direct;array;deep;' then
            Error('hits %1', Hits);
    end;
}

codeunit 60985 "TMB Tests B"
{
    Subtype = Test;

    // Main keeps no binding in the default order, and only the direct global's in strict order. Nobody measured the other two.
    [Test]
    procedure NextCodeunitKeepsNoArrayOrDeeperBinding()
    var
        Publisher: Codeunit "TMB Publisher";
        Hits: Text;
    begin
        Hits := Publisher.Raise();
        if not (Hits in ['', 'direct;']) then
            Error('hits %1', Hits);
    end;
}

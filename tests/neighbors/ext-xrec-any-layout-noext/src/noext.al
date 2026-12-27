// A Location card of the app under test while no app declares a table extension of Location: an app of its own, because an
// extension in ../ext-xrec-any-layout would be one of this table's.
codeunit 50150 "NN Log"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Add(Value: Text)
    begin
        Log += Value + ';';
    end;

    procedure Get(): Text
    begin
        exit(Log);
    end;
}

page 50151 "NN Delayed Location"
{
    PageType = Card;
    SourceTable = Location;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                trigger OnAction()
                var
                    Location: Record Location;
                    L: Codeunit "NN Log";
                begin
                    L.Add(Format(not Location.IsEmpty()));
                end;
            }
        }
    }
}

codeunit 50152 "NN Tests"
{
    Subtype = Test;

    [Test]
    procedure Location_DelayedCard_Action_NoExtension()
    var
        Location: Record Location;
        L: Codeunit "NN Log";
        Card: TestPage "NN Delayed Location";
    begin
        Location.DeleteAll();
        Card.OpenNew();
        Card.Code.SetValue('A');
        Card.Look.Invoke();
        Card.Close();
        if L.Get() <> 'No;' then
            Error('log: %1', L.Get());
        Location.Get('A');
    end;
}

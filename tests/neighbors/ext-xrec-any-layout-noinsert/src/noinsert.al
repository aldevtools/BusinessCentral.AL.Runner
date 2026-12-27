// A Location card whose five table extensions declare no trigger: a layout main does not serve and no cell holds. An app of
// its own, because its extensions would change the layout of the other two apps.
tableextension 50161 "NI F1" extends Location { fields { field(50161; "NI F1"; Integer) { } } }
tableextension 50162 "NI F2" extends Location { fields { field(50162; "NI F2"; Integer) { } } }
tableextension 50163 "NI F3" extends Location { fields { field(50163; "NI F3"; Integer) { } } }
tableextension 50164 "NI F4" extends Location { fields { field(50164; "NI F4"; Integer) { } } }
tableextension 50165 "NI F5" extends Location { fields { field(50165; "NI F5"; Integer) { } } }

codeunit 50170 "NI Log"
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

page 50171 "NI Delayed Location"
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
                    L: Codeunit "NI Log";
                begin
                    L.Add(Format(not Location.IsEmpty()));
                end;
            }
        }
    }
}

codeunit 50172 "NI Tests"
{
    Subtype = Test;

    [Test]
    procedure Location_DelayedCard_Action_FieldOnlyExtensions()
    var
        Location: Record Location;
        L: Codeunit "NI Log";
        Card: TestPage "NI Delayed Location";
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

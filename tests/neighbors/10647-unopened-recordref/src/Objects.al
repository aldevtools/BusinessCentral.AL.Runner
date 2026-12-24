table 50900 "NB Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50900 "NB Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnAsk()
    begin
    end;
}

codeunit 50901 "NB Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Pub", 'OnAsk', '', false, false)]
    local procedure Ask()
    var
        R: RecordRef;
    begin
        R.Open(50900);
        R.Close();
        R.ClearMarks();
    end;
}

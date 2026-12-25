// Another app's OnBeforeDeleteEvent subscriber on Purchase Header. It acts only in a mode a test sets.
codeunit 50200 "NB Other Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Get(): Text
    begin
        exit(Mode);
    end;
}

codeunit 50201 "NB Other Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", OnBeforeDeleteEvent, '', false, false)]
    local procedure OnBeforeDeletePH(var Rec: Record "Purchase Header"; RunTrigger: Boolean)
    var
        Other: Codeunit "NB Other Mode";
        Txt: Text;
    begin
        if not RunTrigger then
            exit;
        case Other.Get() of
            'read':
                Txt := Rec."Your Reference";
            'assign':
                Rec."Your Reference" := 'SUB';
            'validate':
                Rec.Validate("Your Reference", 'SUBV');
            'getfilters':
                Txt := Rec.GetFilters();
        end;
    end;
}

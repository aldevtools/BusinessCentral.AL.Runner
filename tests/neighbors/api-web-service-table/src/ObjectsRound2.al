// Obsolete states: Pending is measured on the 28 series only, an explicit No not at all.
page 50120 "NB AWS Pending"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    APIVersion = 'v1.0';
    EntityName = 'nbPending';
    EntitySetName = 'nbPendings';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    ObsoleteState = Pending;
    ObsoleteReason = 'neighbor';

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { }
            }
        }
    }
}

page 50121 "NB AWS Obsolete No"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    APIVersion = 'v1.0';
    EntityName = 'nbObsoleteNo';
    EntitySetName = 'nbObsoleteNos';
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    ObsoleteState = No;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(id; Rec.SystemId) { }
            }
        }
    }
}

table 50100 "NB AWS Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50101 "NB AWS One"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    APIVersion = 'v1.0';
    EntityName = 'nbOne';
    EntitySetName = 'nbOnes';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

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

page 50102 "NB AWS Two"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    APIVersion = 'v2.0', 'v1.0';
    EntityName = 'nbTwo';
    EntitySetName = 'nbTwos';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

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

page 50103 "NB AWS Card"
{
    PageType = Card;
    SourceTable = "NB AWS Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }
}

query 50104 "NB AWS Query"
{
    QueryType = API;
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    APIVersion = 'v1.0';
    EntityName = 'nbQuery';
    EntitySetName = 'nbQueries';

    elements
    {
        dataitem(Row; "NB AWS Row")
        {
            column(id; Id) { }
        }
    }
}

// Not measured: an API page that declares no publisher and no group.
page 50105 "NB AWS No Group"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIVersion = 'v1.0';
    EntityName = 'nbNoGroup';
    EntitySetName = 'nbNoGroups';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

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

// Not measured: an API page that declares no version.
page 50106 "NB AWS No Version"
{
    PageType = API;
    SourceTable = "NB AWS Row";
    APIPublisher = 'nbaws';
    APIGroup = 'nbGroup';
    EntityName = 'nbNoVersion';
    EntitySetName = 'nbNoVersions';
    ODataKeyFields = SystemId;
    DelayedInsert = true;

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

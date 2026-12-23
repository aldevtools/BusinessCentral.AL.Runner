// Rows for the flag of a shared view on the xRec of a later extension trigger: which acts on Rec leave a read of xRec's
// fields clean, and what a read of its view records. The act comes from a subscriber or from a called codeunit.
codeunit 52250 "NT11105 Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Start(NewMode: Text)
    begin
        Lines := '';
        Mode := NewMode;
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;

    procedure Who(): Text
    begin
        if Mode <> '' then
            exit(Mode.Split(':').Get(1));
    end;

    procedure Act(): Text
    begin
        if Mode <> '' then
            exit(Mode.Split(':').Get(2));
    end;

    procedure Read(): Text
    begin
        if Mode <> '' then
            exit(Mode.Split(':').Get(3));
    end;
}

codeunit 52251 "NT11105 Acts"
{
    procedure Run(var Loc: Record Location; Act: Text)
    begin
        case Act of
            'setrange':
                Loc.SetRange(Name, 'R');
            'setfilter':
                Loc.SetFilter(Name, 'R*');
            'setkey':
                Loc.SetCurrentKey(Name);
            'reset':
                Loc.Reset();
            'mark':
                Loc.Mark(true);
        end;
    end;
}

codeunit 52252 "NT11105 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::Location, 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record Location; RunTrigger: Boolean)
    var
        Log: Codeunit "NT11105 Log";
        Acts: Codeunit "NT11105 Acts";
    begin
        if Log.Who() = 'sub' then
            Acts.Run(Rec, Log.Act());
    end;
}

tableextension 52253 "NT11105 Location Ext" extends Location
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NT11105 Log";
        Acts: Codeunit "NT11105 Acts";
    begin
        if Log.Who() = 'cu' then
            Acts.Run(Rec, Log.Act());
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NT11105 Log";
    begin
        case Log.Read() of
            'fields':
                Log.Add('x=' + xRec.Code + '/' + xRec.Name);
            'count':
                Log.Add('n=' + Format(xRec.Count()));
        end;
    end;
}

namespace Nb.Lib;

table 50100 Doc
{
    fields
    {
        field(1; "Code"; Code[10]) { }
    }

    procedure Describe(): Text
    begin
        exit('lib:' + "Code");
    end;
}

codeunit 50101 "Doc Maker"
{
    procedure Make() R: Record Doc
    begin
        R."Code" := 'LIB';
    end;
}

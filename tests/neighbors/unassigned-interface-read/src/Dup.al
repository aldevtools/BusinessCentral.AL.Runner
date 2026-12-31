namespace NB.Dup;

interface "NB IDup"
{
    procedure Name(): Text;
}

codeunit 78629 "NB Dup Shape" implements "NB IDup"
{
    procedure Name(): Text
    begin
        exit('d');
    end;
}

codeunit 78630 "NB Dup Maker"
{
    procedure Make(): Interface "NB IDup"
    var
        Impl: Codeunit "NB Dup Shape";
    begin
        exit(Impl);
    end;
}

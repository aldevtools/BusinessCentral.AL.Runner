namespace NB.Ns;

interface "NB INs"
{
    procedure Name(): Text;
}

codeunit 78628 "NB Ns Shape" implements "NB INs"
{
    procedure Name(): Text
    begin
        exit('n');
    end;
}

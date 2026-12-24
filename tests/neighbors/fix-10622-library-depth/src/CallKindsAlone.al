codeunit 84862 "CNP Call Install"
{
    Subtype = Install;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84863 "CNP Call Upgrade"
{
    Subtype = Upgrade;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

// Who keeps a codeunit whose global array a procedure returns: BC, the 28 series minor 5.
codeunit 50292 "RAX LS Box"
{
    var
        T: Text;

    procedure SetVal(V: Text) begin T := V; end;
    procedure GetVal(): Text begin exit(T); end;
}
codeunit 50293 "RAX LS Holder"
{
    var
        A: array[3] of Codeunit "RAX LS Box";

    procedure Seed() begin A[2].SetVal('s'); end;
    procedure Arr(): array[3] of Codeunit "RAX LS Box" begin exit(A); end;
}
codeunit 50294 "RAX LS Src"
{
    var
        GL: List of [Codeunit "RAX LS Holder"];

    procedure LocalList(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
        L: List of [Codeunit "RAX LS Holder"];
    begin
        H.Seed();
        L.Add(H);
        exit(H.Arr());
    end;

    procedure ListOnly(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
    begin
        H.Seed();
        GL.Add(H);
        exit(GL.Get(1).Arr());
    end;
}
codeunit 50295 "RAX LS T"
{
    Subtype = Test;

    [Test]
    procedure LocalList_Idx()
    var
        S: Codeunit "RAX LS Src";
    begin
        Error('BC ends the test here, got %1', S.LocalList()[2].GetVal());
    end;

    [Test]
    procedure ListOnly_Idx()
    var
        S: Codeunit "RAX LS Src";
    begin
        if S.ListOnly()[2].GetVal() <> 's' then
            Error('BC reads s');
    end;
}
codeunit 50296 "RAX LS Src2"
{
    var
        GD: Dictionary of [Integer, Codeunit "RAX LS Holder"];

    procedure LocalListOnly(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
        L: List of [Codeunit "RAX LS Holder"];
    begin
        H.Seed();
        L.Add(H);
        Clear(H);
        exit(L.Get(1).Arr());
    end;

    procedure LocalDict(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
        D: Dictionary of [Integer, Codeunit "RAX LS Holder"];
    begin
        H.Seed();
        D.Add(1, H);
        exit(H.Arr());
    end;

    procedure GlobalDict(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
    begin
        H.Seed();
        GD.Add(1, H);
        exit(H.Arr());
    end;

    procedure CallerList(var L: List of [Codeunit "RAX LS Holder"]): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
    begin
        H.Seed();
        L.Add(H);
        exit(H.Arr());
    end;

    procedure NoList(): array[3] of Codeunit "RAX LS Box"
    var
        H: Codeunit "RAX LS Holder";
    begin
        H.Seed();
        exit(H.Arr());
    end;
}
codeunit 50297 "RAX LS T2"
{
    Subtype = Test;

    [Test]
    procedure LocalListOnly_Idx()
    var
        S: Codeunit "RAX LS Src2";
    begin
        Error('BC ends the test here, got %1', S.LocalListOnly()[2].GetVal());
    end;

    [Test]
    procedure LocalDict_Idx()
    var
        S: Codeunit "RAX LS Src2";
    begin
        Error('BC ends the test here, got %1', S.LocalDict()[2].GetVal());
    end;

    [Test]
    procedure GlobalDict_Idx()
    var
        S: Codeunit "RAX LS Src2";
    begin
        if S.GlobalDict()[2].GetVal() <> 's' then
            Error('BC reads s');
    end;

    [Test]
    procedure CallerList_Idx()
    var
        S: Codeunit "RAX LS Src2";
        L: List of [Codeunit "RAX LS Holder"];
    begin
        if S.CallerList(L)[2].GetVal() <> 's' then
            Error('BC reads s');
    end;

    [Test]
    procedure NoList_Idx()
    var
        S: Codeunit "RAX LS Src2";
    begin
        Error('BC ends the test here, got %1', S.NoList()[2].GetVal());
    end;
}

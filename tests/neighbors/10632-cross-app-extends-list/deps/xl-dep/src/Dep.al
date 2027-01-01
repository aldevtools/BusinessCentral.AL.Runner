// The other app: F* are its lists (FL, FM) and chains (FC, FD), the rest its roots.
interface "XL ListFF A"
{
    procedure a(): Text;
}

interface "XL ListFF B"
{
    procedure b(): Text;
}

interface "XL ListFH A"
{
    procedure a(): Text;
}

interface "XL ListFFF A"
{
    procedure a(): Text;
}

interface "XL ListFFF B"
{
    procedure b(): Text;
}

interface "XL ListFFF C"
{
    procedure c(): Text;
}

interface "XL ListFHEnumH A"
{
    procedure a(): Text;
}

interface "XL OneOverList A"
{
    procedure a(): Text;
}

interface "XL ListOverHomelist A"
{
    procedure a(): Text;
}

interface "XL OneOverFrootBeside A"
{
    procedure a(): Text;
}

interface "XL HdiamondDirect A"
{
    procedure a(): Text;
}

interface "XL FlistCuH A"
{
    procedure a(): Text;
}

interface "XL FlistCuH B"
{
    procedure b(): Text;
}

interface "XL FlistCuH FL" extends "XL FlistCuH A", "XL FlistCuH B"
{
    procedure fl(): Text;
}

interface "XL FlistCuF A"
{
    procedure a(): Text;
}

interface "XL FlistCuF B"
{
    procedure b(): Text;
}

interface "XL FlistCuF FL" extends "XL FlistCuF A", "XL FlistCuF B"
{
    procedure fl(): Text;
}

codeunit 50401 "XL FlistCuF I" implements "XL FlistCuF FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL FlistEnF A"
{
    procedure a(): Text;
}

interface "XL FlistEnF B"
{
    procedure b(): Text;
}

interface "XL FlistEnF FL" extends "XL FlistEnF A", "XL FlistEnF B"
{
    procedure fl(): Text;
}

codeunit 50402 "XL FlistEnF J" implements "XL FlistEnF FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

enum 50403 "XL FlistEnF E" implements "XL FlistEnF FL"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL FlistEnF FL" = "XL FlistEnF J";
    }
}

interface "XL FchainCuH A"
{
    procedure a(): Text;
}

interface "XL FchainCuH B"
{
    procedure b(): Text;
}

interface "XL FchainCuH FL" extends "XL FchainCuH A", "XL FchainCuH B"
{
    procedure fl(): Text;
}

interface "XL FchainCuH FC" extends "XL FchainCuH FL"
{
    procedure fc(): Text;
}

interface "XL FchainCuF A"
{
    procedure a(): Text;
}

interface "XL FchainCuF B"
{
    procedure b(): Text;
}

interface "XL FchainCuF FL" extends "XL FchainCuF A", "XL FchainCuF B"
{
    procedure fl(): Text;
}

interface "XL FchainCuF FC" extends "XL FchainCuF FL"
{
    procedure fc(): Text;
}

codeunit 50404 "XL FchainCuF I" implements "XL FchainCuF FC"
{
    procedure fc(): Text
    begin
        exit('I.fc');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL Fchain2 A"
{
    procedure a(): Text;
}

interface "XL Fchain2 B"
{
    procedure b(): Text;
}

interface "XL Fchain2 FL" extends "XL Fchain2 A", "XL Fchain2 B"
{
    procedure fl(): Text;
}

interface "XL Fchain2 FC" extends "XL Fchain2 FL"
{
    procedure fc(): Text;
}

interface "XL Fchain2 FD" extends "XL Fchain2 FC"
{
    procedure fd(): Text;
}

interface "XL OneOverFlist A"
{
    procedure a(): Text;
}

interface "XL OneOverFlist B"
{
    procedure b(): Text;
}

interface "XL OneOverFlist FL" extends "XL OneOverFlist A", "XL OneOverFlist B"
{
    procedure fl(): Text;
}

interface "XL OneOverFchain A"
{
    procedure a(): Text;
}

interface "XL OneOverFchain B"
{
    procedure b(): Text;
}

interface "XL OneOverFchain FL" extends "XL OneOverFchain A", "XL OneOverFchain B"
{
    procedure fl(): Text;
}

interface "XL OneOverFchain FC" extends "XL OneOverFchain FL"
{
    procedure fc(): Text;
}

interface "XL TwoOverFlist A"
{
    procedure a(): Text;
}

interface "XL TwoOverFlist B"
{
    procedure b(): Text;
}

interface "XL TwoOverFlist FL" extends "XL TwoOverFlist A", "XL TwoOverFlist B"
{
    procedure fl(): Text;
}

interface "XL ListOverOneOverFlist A"
{
    procedure a(): Text;
}

interface "XL ListOverOneOverFlist B"
{
    procedure b(): Text;
}

interface "XL ListOverOneOverFlist FL" extends "XL ListOverOneOverFlist A", "XL ListOverOneOverFlist B"
{
    procedure fl(): Text;
}

interface "XL FlistsShareRoot A"
{
    procedure a(): Text;
}

interface "XL FlistsShareRoot B"
{
    procedure b(): Text;
}

interface "XL FlistsShareRoot C"
{
    procedure c(): Text;
}

interface "XL FlistsShareRoot FL" extends "XL FlistsShareRoot A", "XL FlistsShareRoot B"
{
    procedure fl(): Text;
}

interface "XL FlistsShareRoot FM" extends "XL FlistsShareRoot A", "XL FlistsShareRoot C"
{
    procedure fm(): Text;
}

interface "XL FlistBesideHlist A"
{
    procedure a(): Text;
}

interface "XL FlistBesideHlist B"
{
    procedure b(): Text;
}

interface "XL FlistBesideHlist FL" extends "XL FlistBesideHlist A", "XL FlistBesideHlist B"
{
    procedure fl(): Text;
}

interface "XL FdefOmit D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL FdefOver D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL FdefOneOverListOmit D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL Fdef2 D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL Fdef2 E2"
{
    procedure e2req(): Text;
    procedure e2def(): Text
    begin
        exit('default e2def');
    end;
}

interface "XL OwnOmit A"
{
    procedure a(): Text;
}

interface "XL OwnOver A"
{
    procedure a(): Text;
}

interface "XL OwnBelowOver A"
{
    procedure a(): Text;
}

interface "XL OwnCallsHrootOmit A"
{
    procedure a(): Text;
}

interface "XL Flist3 A"
{
    procedure a(): Text;
}

interface "XL Flist3 B"
{
    procedure b(): Text;
}

interface "XL Flist3 C"
{
    procedure c(): Text;
}

interface "XL Flist3 FL" extends "XL Flist3 A", "XL Flist3 B", "XL Flist3 C"
{
    procedure fl(): Text;
}

interface "XL ListFlistH A"
{
    procedure a(): Text;
}

interface "XL ListFlistH B"
{
    procedure b(): Text;
}

interface "XL ListFlistH FL" extends "XL ListFlistH A", "XL ListFlistH B"
{
    procedure fl(): Text;
}

interface "XL ListFlistF A"
{
    procedure a(): Text;
}

interface "XL ListFlistF B"
{
    procedure b(): Text;
}

interface "XL ListFlistF C"
{
    procedure c(): Text;
}

interface "XL ListFlistF FL" extends "XL ListFlistF A", "XL ListFlistF B"
{
    procedure fl(): Text;
}

interface "XL FlistOfFlist A"
{
    procedure a(): Text;
}

interface "XL FlistOfFlist B"
{
    procedure b(): Text;
}

interface "XL FlistOfFlist C"
{
    procedure c(): Text;
}

interface "XL FlistOfFlist FL" extends "XL FlistOfFlist A", "XL FlistOfFlist B"
{
    procedure fl(): Text;
}

interface "XL FlistOfFlist FM" extends "XL FlistOfFlist FL", "XL FlistOfFlist C"
{
    procedure fm(): Text;
}

interface "XL FlistOfOne A"
{
    procedure a(): Text;
}

interface "XL FlistOfOne B"
{
    procedure b(): Text;
}

interface "XL FlistOfOne FO" extends "XL FlistOfOne A"
{
    procedure fo(): Text;
}

interface "XL FlistOfOne FL" extends "XL FlistOfOne FO", "XL FlistOfOne B"
{
    procedure fl(): Text;
}

interface "XL Fdiamond A"
{
    procedure a(): Text;
}

interface "XL Fdiamond FO" extends "XL Fdiamond A"
{
    procedure fo(): Text;
}

interface "XL Fdiamond FP" extends "XL Fdiamond A"
{
    procedure fp(): Text;
}

interface "XL Fdiamond FL" extends "XL Fdiamond FO", "XL Fdiamond FP"
{
    procedure fl(): Text;
}

interface "XL FoneInList A"
{
    procedure a(): Text;
}

interface "XL FoneInList FO" extends "XL FoneInList A"
{
    procedure fo(): Text;
}

interface "XL HoneInList A"
{
    procedure a(): Text;
}

interface "XL Hdiamond A"
{
    procedure a(): Text;
}

interface "XL Flist3CuF A"
{
    procedure a(): Text;
}

interface "XL Flist3CuF B"
{
    procedure b(): Text;
}

interface "XL Flist3CuF C"
{
    procedure c(): Text;
}

interface "XL Flist3CuF FL" extends "XL Flist3CuF A", "XL Flist3CuF B", "XL Flist3CuF C"
{
    procedure fl(): Text;
}

codeunit 50405 "XL Flist3CuF I" implements "XL Flist3CuF FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;

    procedure c(): Text
    begin
        exit('I.c');
    end;
}

interface "XL Flist3EnF A"
{
    procedure a(): Text;
}

interface "XL Flist3EnF B"
{
    procedure b(): Text;
}

interface "XL Flist3EnF C"
{
    procedure c(): Text;
}

interface "XL Flist3EnF FL" extends "XL Flist3EnF A", "XL Flist3EnF B", "XL Flist3EnF C"
{
    procedure fl(): Text;
}

codeunit 50406 "XL Flist3EnF J" implements "XL Flist3EnF FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;

    procedure c(): Text
    begin
        exit('J.c');
    end;
}

enum 50407 "XL Flist3EnF E" implements "XL Flist3EnF FL"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL Flist3EnF FL" = "XL Flist3EnF J";
    }
}

interface "XL Flist12 R0"
{
    procedure r0(): Text;
}

interface "XL Flist12 R1"
{
    procedure r1(): Text;
}

interface "XL Flist12 R2"
{
    procedure r2(): Text;
}

interface "XL Flist12 R3"
{
    procedure r3(): Text;
}

interface "XL Flist12 R4"
{
    procedure r4(): Text;
}

interface "XL Flist12 R5"
{
    procedure r5(): Text;
}

interface "XL Flist12 R6"
{
    procedure r6(): Text;
}

interface "XL Flist12 R7"
{
    procedure r7(): Text;
}

interface "XL Flist12 R8"
{
    procedure r8(): Text;
}

interface "XL Flist12 R9"
{
    procedure r9(): Text;
}

interface "XL Flist12 R10"
{
    procedure r10(): Text;
}

interface "XL Flist12 R11"
{
    procedure r11(): Text;
}

interface "XL Flist12 FL" extends "XL Flist12 R0", "XL Flist12 R1", "XL Flist12 R2", "XL Flist12 R3", "XL Flist12 R4", "XL Flist12 R5", "XL Flist12 R6", "XL Flist12 R7", "XL Flist12 R8", "XL Flist12 R9", "XL Flist12 R10", "XL Flist12 R11"
{
    procedure fl(): Text;
}

interface "XL Flist12CuF R0"
{
    procedure r0(): Text;
}

interface "XL Flist12CuF R1"
{
    procedure r1(): Text;
}

interface "XL Flist12CuF R2"
{
    procedure r2(): Text;
}

interface "XL Flist12CuF R3"
{
    procedure r3(): Text;
}

interface "XL Flist12CuF R4"
{
    procedure r4(): Text;
}

interface "XL Flist12CuF R5"
{
    procedure r5(): Text;
}

interface "XL Flist12CuF R6"
{
    procedure r6(): Text;
}

interface "XL Flist12CuF R7"
{
    procedure r7(): Text;
}

interface "XL Flist12CuF R8"
{
    procedure r8(): Text;
}

interface "XL Flist12CuF R9"
{
    procedure r9(): Text;
}

interface "XL Flist12CuF R10"
{
    procedure r10(): Text;
}

interface "XL Flist12CuF R11"
{
    procedure r11(): Text;
}

interface "XL Flist12CuF FL" extends "XL Flist12CuF R0", "XL Flist12CuF R1", "XL Flist12CuF R2", "XL Flist12CuF R3", "XL Flist12CuF R4", "XL Flist12CuF R5", "XL Flist12CuF R6", "XL Flist12CuF R7", "XL Flist12CuF R8", "XL Flist12CuF R9", "XL Flist12CuF R10", "XL Flist12CuF R11"
{
    procedure fl(): Text;
}

codeunit 50408 "XL Flist12CuF I" implements "XL Flist12CuF FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure r0(): Text
    begin
        exit('I.r0');
    end;

    procedure r1(): Text
    begin
        exit('I.r1');
    end;

    procedure r2(): Text
    begin
        exit('I.r2');
    end;

    procedure r3(): Text
    begin
        exit('I.r3');
    end;

    procedure r4(): Text
    begin
        exit('I.r4');
    end;

    procedure r5(): Text
    begin
        exit('I.r5');
    end;

    procedure r6(): Text
    begin
        exit('I.r6');
    end;

    procedure r7(): Text
    begin
        exit('I.r7');
    end;

    procedure r8(): Text
    begin
        exit('I.r8');
    end;

    procedure r9(): Text
    begin
        exit('I.r9');
    end;

    procedure r10(): Text
    begin
        exit('I.r10');
    end;

    procedure r11(): Text
    begin
        exit('I.r11');
    end;
}

interface "XL FlistEnFExtended A"
{
    procedure a(): Text;
}

interface "XL FlistEnFExtended B"
{
    procedure b(): Text;
}

interface "XL FlistEnFExtended FL" extends "XL FlistEnFExtended A", "XL FlistEnFExtended B"
{
    procedure fl(): Text;
}

codeunit 50409 "XL FlistEnFExtended J" implements "XL FlistEnFExtended FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

enum 50410 "XL FlistEnFExtended E" implements "XL FlistEnFExtended FL"
{
    Extensible = true;

    value(0; Plain)
    {
        Implementation = "XL FlistEnFExtended FL" = "XL FlistEnFExtended J";
    }
}

interface "XL FlistEnFTwoListed A"
{
    procedure a(): Text;
}

interface "XL FlistEnFTwoListed B"
{
    procedure b(): Text;
}

interface "XL FlistEnFTwoListed FL" extends "XL FlistEnFTwoListed A", "XL FlistEnFTwoListed B"
{
    procedure fl(): Text;
}

codeunit 50411 "XL FlistEnFTwoListed J" implements "XL FlistEnFTwoListed FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

enum 50412 "XL FlistEnFTwoListed E" implements "XL FlistEnFTwoListed FL", "XL FlistEnFTwoListed A"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL FlistEnFTwoListed FL" = "XL FlistEnFTwoListed J", "XL FlistEnFTwoListed A" = "XL FlistEnFTwoListed J";
    }
}

interface "XL FlistEnH A"
{
    procedure a(): Text;
}

interface "XL FlistEnH B"
{
    procedure b(): Text;
}

interface "XL FlistEnH FL" extends "XL FlistEnH A", "XL FlistEnH B"
{
    procedure fl(): Text;
}

interface "XL Flist3EnH A"
{
    procedure a(): Text;
}

interface "XL Flist3EnH B"
{
    procedure b(): Text;
}

interface "XL Flist3EnH C"
{
    procedure c(): Text;
}

interface "XL Flist3EnH FL" extends "XL Flist3EnH A", "XL Flist3EnH B", "XL Flist3EnH C"
{
    procedure fl(): Text;
}

interface "XL HoneInListEnH A"
{
    procedure a(): Text;
}

interface "XL OneOverFlistEnH A"
{
    procedure a(): Text;
}

interface "XL OneOverFlistEnH B"
{
    procedure b(): Text;
}

interface "XL OneOverFlistEnH FL" extends "XL OneOverFlistEnH A", "XL OneOverFlistEnH B"
{
    procedure fl(): Text;
}

interface "XL FlistFdefOmit D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL FlistFdefOmit B"
{
    procedure b(): Text;
}

interface "XL FlistFdefOmit FL" extends "XL FlistFdefOmit D", "XL FlistFdefOmit B"
{
    procedure fl(): Text;
}

interface "XL OwnOverFlistOmit A"
{
    procedure a(): Text;
}

interface "XL OwnOverFlistOmit B"
{
    procedure b(): Text;
}

interface "XL OwnOverFlistOmit FL" extends "XL OwnOverFlistOmit A", "XL OwnOverFlistOmit B"
{
    procedure fl(): Text;
}

interface "XL FlistOwnOmit A"
{
    procedure a(): Text;
}

interface "XL FlistOwnOmit B"
{
    procedure b(): Text;
}

interface "XL FlistOwnOmit FL" extends "XL FlistOwnOmit A", "XL FlistOwnOmit B"
{
    procedure fl(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

interface "XL HdefBesideFrootOmit A"
{
    procedure a(): Text;
}

interface "XL FdefEnHOver D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL FdefOneBesideListOmit D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL OwnAndFdefOver D"
{
    procedure req(): Text;
    procedure def(): Text
    begin
        exit('default def');
    end;
}

interface "XL OwnCallsFrootOmit A"
{
    procedure a(): Text;
}

table 50300 "R Row" { fields { field(1; No; Code[20]) { } }
    procedure Zqxwv(): Text begin exit('Tbl'); end; }
codeunit 50301 "R TableNo" { TableNo = "R Row";
    trigger OnRun() begin end;
    procedure Read(): Text var S: Text; begin S := Zqxwv(); exit(S); end;
    procedure Zqxwv(): Integer begin exit(5); end; }
codeunit 50310 "R Tests" { Subtype = Test;
    [Test] procedure Other() begin if 1 <> 1 then Error('x'); end;
    [Test] procedure ProcBare() var C: Codeunit "R TableNo"; begin if C.Read() = '' then Error('empty'); end; }

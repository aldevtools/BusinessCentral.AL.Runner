table 50300 "R Row" { fields { field(1; No; Code[20]) { } }
    procedure Caption(): Text begin exit('Tbl'); end; }
page 50301 "R Card" { PageType = Card; SourceTable = "R Row";
    procedure Read(): Text var S: Text; begin S := Caption(); exit(S); end;
    procedure Caption(): Integer begin exit(5); end; }
codeunit 50310 "R Tests" { Subtype = Test;
    [Test] procedure Other() begin if 1 <> 1 then Error('x'); end;
    [Test] procedure PageBare() var P: Page "R Card"; begin if P.Read() = '' then Error('empty'); end; }

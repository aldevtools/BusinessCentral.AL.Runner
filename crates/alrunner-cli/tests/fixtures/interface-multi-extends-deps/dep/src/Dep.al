// Interfaces of another app, no default members. Only R5 DTop has the facts of cell BaseFromAnotherApp of corpus
// pull request 1786 (IxMultiExtends.al): no bases, extended only by local interfaces that list two or more bases.
interface "R5 DL1" { procedure L1(): Text; }
interface "R5 DL2" { procedure L2(): Text; }
// A list of bases declared in this app.
interface "R5 DLBoth" extends "R5 DL1", "R5 DL2" { procedure LB(): Text; }
// A chain in this app: DB extends DA.
interface "R5 DA" { procedure A(): Text; }
interface "R5 DB" extends "R5 DA" { procedure B(): Text; }
interface "R5 DTop" { procedure Top(): Text; }
interface "R5 DRoot" { procedure Root(): Text; }
interface "R5 DSolo" { procedure Solo(): Text; }
// Review round 6: a root of this app with a default member, a direct base of a list of the other app.
interface "R5 DDef" { procedure DReq(): Text; procedure DDefM(): Text begin exit('ddef'); end; }

from pathlib import Path
import sys
path=Path(sys.argv[1])
s=path.read_text()
anchor="            #[func]\n            /// Get interaction groups mask."
assert s.count(anchor)==1
snippet=Path(__file__).with_name("group-test-observer.rs").read_text()
path.write_text(s.replace(anchor,snippet+"\n"+anchor))

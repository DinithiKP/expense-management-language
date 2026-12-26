from flask import Flask, render_template, request
from pathlib import Path
import subprocess
import tempfile

app = Flask(__name__)
BASE = Path(__file__).resolve().parent

@app.route("/", methods=["GET", "POST"])
def index():
    source = (BASE / "input.eml").read_text()
    output = ""

    if request.method == "POST":
        source = request.form.get("source", "")
        mode = request.form.get("mode", "run")

        with tempfile.TemporaryDirectory() as folder:
            file = Path(folder) / "source.eml"
            file.write_text(source)

            command = [str(BASE / "eml")]

            if mode == "tokens":
                command.append("--tokens")

            command.append(str(file))

            try:
                result = subprocess.run(
                    command,
                    capture_output=True,
                    text=True,
                    timeout=10
                )

                output = result.stdout + result.stderr

            except (OSError, subprocess.TimeoutExpired) as e:
                output = str(e)

    return render_template(
        "index.html",
        source=source,
        output=output
    )

if __name__ == "__main__":
    app.run()
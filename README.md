# Burrito JRE

The automated script for making a 3x smaller JRE, it even fixes itself 🫶. It modularises its dependencies (Kotlin, Ktor, Coroutines, Serialization etc), for the Mac and Server

---

## 1. Build the JRE (for MacOS and Linux aarch64)
Dw it checks which OS you are on automatically because it is just so fancy

```bash
bash make.sh

...

Output: `./burrito-jre-embedded/`
```

---

## 2. Compile & Run `main.kt`

Inside a development folder:

1. **Verify your `args` file** exists in the directory (generated automatically by `./make.sh`):
   ```text
   # This file is generated for you. It contains the exact, 
   # colon-separated classpath to all 25 of your patched libraries.
   ```
   

2. **Compile** (clean command, no warnings hopefully):
   ```bash
   kotlinc main.kt -d main.jar @args
   ```

3. **Run** (thx to the Burrito, no classpath libraries needed):
   ```bash
   ../burrito-jre-embedded/bin/java -cp main.jar MainKt
   ```

---

## 3. IntelliJ Configuration Checklist
Because it is hard to remember

### Step 1: Set the SDK
1. Open **Project Structure** (`Cmd + ;`).
2. Go to **Platform Settings > SDKs** -> Click **`+`** -> **Add JDK...** -> Select `/bleh/bleh/bleh/burrito-jre-embedded`. (Automatically named *Burrito JRE 21*).
3. Go to **Project Settings > Project** -> Set **SDK** to `Burrito`.

### Step 2: Prevent Gradle Crashes (This happened during testing </3)
Because the JRE contains a custom system-level logging library, running Gradle on your custom JRE will crash. Fix this inside IntelliJ's settings:

1. Open **Preferences/Settings** (`Cmd + ,`).
2. Go to **Build, Execution, Deployment > Build Tools > Gradle**.
3. **Gradle JVM:** Change from *Project SDK* to your clean system JDK (e.g., `corretto-21`).
4. **Build and run using:** Change from *Gradle* to **IntelliJ IDEA**.
5. **Run tests using:** Change from *Gradle* to **IntelliJ IDEA**.

Sorry future me, this happens per project </3
```
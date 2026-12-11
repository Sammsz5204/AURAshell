import java.nio.file.*;
import java.util.*;

/** Java source launcher for the shared, reversible user installation. */
class AURAshellInstaller {
    public static void main(String[] args) throws Exception {
        var source = System.getProperty("jdk.launcher.sourcefile");
        var base = source != null ? Path.of(source).toRealPath().getParent()
                : Path.of(AURAshellInstaller.class.getProtectionDomain().getCodeSource().getLocation().toURI());
        var script = base.resolve("install.py");
        if (!Files.isRegularFile(script))
            throw new IllegalStateException("Run the installer from the AURAshell checkout");
        var cmd = new ArrayList<>(List.of("python3", "-B", script.toString()));
        cmd.addAll(List.of(args));
        System.exit(new ProcessBuilder(cmd).inheritIO().start().waitFor());
    }
}

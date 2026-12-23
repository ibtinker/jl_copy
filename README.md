# Send JL to ECAP

A small Windows tool for schools that work with [ECAP](https://yhecap.org). It makes a locked copy of your JL database and puts it on your Desktop, ready to send to us. Only ECAP can open the copy.

### [Download the tool](https://github.com/ibtinker/jl_copy/raw/main/Send-JL-to-ECAP.zip)

## How to use it

Use a computer that has the JL program, signed in to Windows as the person who uses JL.

1. Close JL on every computer, if you can.
2. Download the tool with the link above.
3. Right-click the downloaded file, **Send-JL-to-ECAP.zip**, choose **Extract All**, and click **Extract**.
4. A new folder opens. Double-click **Send JL to ECAP**. (The other file, `copy_jl`, is part of the tool. You don't need to open it.)
5. Wait for the green **DONE!** message. It can take several minutes, so please don't close the window.
6. A new file is now on your Desktop. Its name has today's date and your computer's name, like `2026-12-23 JL For ECAP OFFICE1.ecap`.
7. Call us at **(917) 914-8655** and we'll tell you how to send it.

**Send us only this new file.** Please don't send the JL database itself, because it isn't locked.

## If something goes wrong

| What you see | What to do |
|---|---|
| Windows warns that it doesn't recognize the file | This is common for small tools like this one. If you downloaded it from this page, click **More info**, then **Run anyway**, or just **Run**. Not sure? Call us first. |
| Your antivirus or browser says **virus** or **threat** | Don't open it and don't turn off your antivirus. Call us. |
| It's **blocked by group policy** or by your administrator | Use the [online version](https://github.com/ibtinker/jl_copy/raw/main/Send-JL-to-ECAP-online.zip). Open the zip and double-click the shortcut inside. It needs internet. |
| **...does not let the tool lock the file** | Call us. We need to be connected to your computer to take the file safely. |
| **Please extract the zip first** | Do step 3, then try again from the new folder. |
| A window with a lot of text opens | You opened `copy_jl`. Close it and double-click **Send JL to ECAP**. |
| **JL was not found on this computer** | Try a computer where you use JL, signed in as the person who uses it. |
| **JL looks open on one of your computers** | Close JL on every computer, then press Enter. |
| The new file won't open on your computer | That's how it should be. Only ECAP can open it. |
| Anything else | Call us at (917) 914-8655. |

## What the tool does

- It finds your JL database and makes a copy. Your own database isn't changed.
- It compresses the copy, locks it with AES-256 encryption, and saves it on your Desktop. The key that opens it stays at ECAP.
- It deletes its unlocked working copy when it's done.
- It doesn't send anything. Nothing leaves your computer until you send the file yourself.
- It doesn't install anything.
- On a few computers with strict security settings it can't lock the file. It tells you so, and makes an unlocked zip only if you're on the phone with us.

You can read everything it does in [copy_jl.ps1](copy_jl.ps1).

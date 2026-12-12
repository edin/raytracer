#Include Once "file.bi"

Type Vec3
    x As Double
    y As Double
    z As Double
End Type

Function AddVec(ByVal a As Vec3, ByVal b As Vec3) As Vec3
    Return Type<Vec3>(a.x + b.x, a.y + b.y, a.z + b.z)
End Function

Function SubVec(ByVal a As Vec3, ByVal b As Vec3) As Vec3
    Return Type<Vec3>(a.x - b.x, a.y - b.y, a.z - b.z)
End Function

Function ScaleVec(ByVal v As Vec3, ByVal k As Double) As Vec3
    Return Type<Vec3>(k * v.x, k * v.y, k * v.z)
End Function

Function MultiplyVec(ByVal a As Vec3, ByVal b As Vec3) As Vec3
    Return Type<Vec3>(a.x * b.x, a.y * b.y, a.z * b.z)
End Function

Function Dot(ByVal a As Vec3, ByVal b As Vec3) As Double
    Return a.x * b.x + a.y * b.y + a.z * b.z
End Function

Function Cross(ByVal a As Vec3, ByVal b As Vec3) As Vec3
    Return Type<Vec3>(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
End Function

Function UnitVec(ByVal v As Vec3) As Vec3
    Return ScaleVec(v, 1.0 / Sqr(Dot(v, v)))
End Function

Type SceneObject
    point As Vec3       ' Plane normal or sphere center.
    radiusSquared As Double
    isPlane As Boolean
End Type

Type SceneLight
    position As Vec3
    tint As Vec3
End Type

Dim Shared objects(0 To 2) As SceneObject = { _
    ((0.0, 1.0, 0.0), 0.0, True), _
    ((0.0, 1.0, -0.25), 1.0, False), _
    ((-1.0, 0.5, 1.5), 0.25, False) }
Dim Shared lights(0 To 3) As SceneLight = { _
    ((-2.0, 2.5, 0.0), (0.49, 0.07, 0.07)), _
    ((1.5, 2.5, 1.5), (0.07, 0.07, 0.49)), _
    ((1.5, 2.5, -1.5), (0.07, 0.49, 0.071)), _
    ((0.0, 3.5, 0.0), (0.21, 0.21, 0.35)) }
Dim Shared black As Vec3 = (0.0, 0.0, 0.0)
Dim Shared grey As Vec3 = (0.5, 0.5, 0.5)
Dim Shared white As Vec3 = (1.0, 1.0, 1.0)

Function Intersects(ByRef obj As SceneObject, ByVal origin As Vec3, _
                    ByVal direction As Vec3, ByRef distance As Double) As Boolean
    If obj.isPlane Then
        Dim denominator As Double = Dot(obj.point, direction)
        If denominator > 0.0 Then Return False
        distance = (Dot(obj.point, origin) + 0.0) / -denominator
        Return True
    End If

    Dim offset As Vec3 = SubVec(obj.point, origin)
    Dim projection As Double = Dot(offset, direction)
    If projection < 0.0 Then Return False
    Dim discriminant As Double = obj.radiusSquared - (Dot(offset, offset) - projection * projection)
    If discriminant < 0.0 Then Return False
    distance = projection - Sqr(discriminant)
    Return distance <> 0.0
End Function

Function TraceRay(ByVal origin As Vec3, ByVal direction As Vec3, ByVal depth As Integer) As Vec3
    Dim closest As Integer = -1
    Dim distance As Double
    For i As Integer = LBound(objects) To UBound(objects)
        Dim candidate As Double
        If Intersects(objects(i), origin, direction, candidate) Then
            If closest < 0 OrElse candidate <= distance Then
                closest = i
                distance = candidate
            End If
        End If
    Next
    If closest < 0 Then Return black

    Dim position As Vec3 = AddVec(ScaleVec(direction, distance), origin)
    Dim normal As Vec3
    Dim diffuse As Vec3 = white
    Dim specular As Vec3 = grey
    Dim roughness As Double = 250.0
    Dim reflectivity As Double = 0.7
    If objects(closest).isPlane Then
        normal = objects(closest).point
        specular = white
        roughness = 150.0
        If (CLngInt(Int(position.x)) + CLngInt(Int(position.z))) Mod 2 <> 0 Then
            reflectivity = 0.1
        Else
            diffuse = black
        End If
    Else
        normal = UnitVec(SubVec(position, objects(closest).point))
    End If
    Dim reflection As Vec3 = SubVec(direction, ScaleVec(ScaleVec(normal, Dot(normal, direction)), 2.0))
    Dim reflectionUnit As Vec3 = UnitVec(reflection)

    Dim result As Vec3 = black
    For i As Integer = LBound(lights) To UBound(lights)
        Dim offset As Vec3 = SubVec(lights(i).position, position)
        Dim lightDistance As Double = Sqr(Dot(offset, offset))
        Dim lightDirection As Vec3 = ScaleVec(offset, 1.0 / lightDistance)
        Dim blocked As Boolean = False
        For j As Integer = LBound(objects) To UBound(objects)
            Dim shadowDistance As Double
            If Intersects(objects(j), position, lightDirection, shadowDistance) AndAlso shadowDistance <= lightDistance Then
                blocked = True
                Exit For
            End If
        Next
        If Not blocked Then
            Dim illumination As Double = Dot(lightDirection, normal)
            Dim highlight As Double = Dot(lightDirection, reflectionUnit)
            Dim diffuseLight As Vec3 = black
            Dim specularLight As Vec3 = black
            If illumination > 0.0 Then diffuseLight = ScaleVec(lights(i).tint, illumination)
            If highlight > 0.0 Then specularLight = ScaleVec(lights(i).tint, highlight ^ roughness)
            result = AddVec(AddVec(result, MultiplyVec(diffuseLight, diffuse)), MultiplyVec(specularLight, specular))
        End If
    Next

    If depth >= 5 Then Return AddVec(result, grey)
    Return AddVec(result, ScaleVec(TraceRay(position, reflection, depth + 1), reflectivity))
End Function

Function ChannelByte(ByVal value As Double) As UByte
    If value <= 0.0 Then Return 0
    If value >= 1.0 Then Return 255
    Return CUByte(Int(value * 255.0))
End Function

Sub WriteLE(header() As UByte, ByVal offset As Integer, ByVal value As ULong, ByVal countBytes As Integer)
    For i As Integer = 0 To countBytes - 1
        header(offset + i) = CUByte((value Shr (8 * i)) And &hff)
    Next
End Sub

Function ParseDimension(ByRef value As String) As Integer
    If Len(value) = 0 Then Return 0
    Dim number As Integer = 0
    For i As Integer = 1 To Len(value)
        Dim digit As Integer = Asc(value, i) - Asc("0")
        If digit < 0 OrElse digit > 9 Then Return 0
        number = number * 10 + digit
        If number > 1073741810 Then Return 0
    Next
    Return number
End Function

Dim imageWidth As Integer = 500, imageHeight As Integer = 500
Dim outputPath As String = "freebasic-raytracer.bmp"
Dim argumentIndex As Integer = 1
Do While Len(Command(argumentIndex)) > 0
    Dim argumentValue As String = Command(argumentIndex + 1)
    If Len(argumentValue) = 0 Then
        Print "Each option must have a value"
        End 1
    End If
    Select Case Command(argumentIndex)
    Case "--width": imageWidth = ParseDimension(argumentValue)
    Case "--height": imageHeight = ParseDimension(argumentValue)
    Case "--output": outputPath = argumentValue
    Case Else
        Print "Unknown option " & Command(argumentIndex)
        End 1
    End Select
    argumentIndex += 2
Loop

If imageWidth < 1 OrElse imageHeight < 1 OrElse CLngInt(imageWidth) * imageHeight > 1073741810 Then
    Print "Invalid bitmap dimensions"
    End 1
End If

Dim pixelBytes As Integer = imageWidth * imageHeight * 4
Dim pixels(0 To pixelBytes - 1) As UByte
Dim camera As Vec3 = (3.0, 2.0, 4.0)
Dim target As Vec3 = (-1.0, 0.5, 0.0)
Dim down As Vec3 = (0.0, -1.0, 0.0)
Dim forward As Vec3 = UnitVec(SubVec(target, camera))
Dim cameraRight As Vec3 = ScaleVec(UnitVec(Cross(forward, down)), 1.5)
Dim cameraUp As Vec3 = ScaleVec(UnitVec(Cross(forward, cameraRight)), 1.5)

Dim started As Double = Timer
For y As Integer = 0 To imageHeight - 1
    Dim dy As Double = -(y - imageHeight / 2.0) / 2.0 / imageHeight
    For x As Integer = 0 To imageWidth - 1
        Dim dx As Double = (x - imageWidth / 2.0) / 2.0 / imageHeight
        Dim direction As Vec3 = UnitVec(AddVec(AddVec(ScaleVec(cameraRight, dx), ScaleVec(cameraUp, dy)), forward))
        Dim tint As Vec3 = TraceRay(camera, direction, 0)
        Dim offset As Integer = (y * imageWidth + x) * 4
        pixels(offset) = ChannelByte(tint.z)
        pixels(offset + 1) = ChannelByte(tint.y)
        pixels(offset + 2) = ChannelByte(tint.x)
        pixels(offset + 3) = 255
    Next
Next
Dim elapsedMs As Double = (Timer - started) * 1000.0

Dim header(0 To 53) As UByte
header(0) = Asc("B")
header(1) = Asc("M")
WriteLE(header(), 2, 54 + pixelBytes, 4)
WriteLE(header(), 10, 54, 4)
WriteLE(header(), 14, 40, 4)
WriteLE(header(), 18, imageWidth, 4)
WriteLE(header(), 22, CULng(-imageHeight), 4)
WriteLE(header(), 26, 1, 2)
WriteLE(header(), 28, 32, 2)
WriteLE(header(), 34, pixelBytes, 4)

Dim fileNumber As Integer = FreeFile
If Open(outputPath For Binary Access Write As #fileNumber) <> 0 Then
    Print "Could not open " & outputPath
    End 1
End If
If Put(#fileNumber, , header()) <> 0 OrElse Put(#fileNumber, , pixels()) <> 0 OrElse FileSetEof(fileNumber) <> 0 Then
    Close #fileNumber
    Print "Could not write " & outputPath
    End 1
End If
Close #fileNumber
Print "render time_ms=" & LTrim(Str(elapsedMs)) & " width=" & LTrim(Str(imageWidth)) & _
      " height=" & LTrim(Str(imageHeight)) & " output=" & Chr(34) & outputPath & Chr(34)
